import VocalisContracts

/// ``LLMService`` adapter over a ``LocalModelRuntime``.
///
/// The adapter owns the contract semantics: prompt and configuration
/// validation, model lifecycle, token indexes, exactly one terminal event,
/// cancellation and timeout. The runtime owns inference. No MLX or Core ML
/// type crosses this type or the contract (NFR-043).
///
/// All mutable state is actor-isolated, so a terminal event is emitted at most
/// once and no token is emitted after it (NFR-013).
public actor LocalLLMService: LLMService {
  /// Always ``ServiceOrigin/live``: this is the production adapter, also when
  /// it is exercised with ``DeterministicStubRuntime``.
  public nonisolated var origin: ServiceOrigin { .live }

  /// Metadata of the loaded model, or `nil` when none is loaded.
  public private(set) var modelMetadata: LLMModelMetadata?

  private struct ActiveGeneration {
    var id: Int
    var continuation: AsyncStream<LLMStreamEvent>.Continuation
    var task: Task<Void, Never>
    var nextTokenIndex = 0
    var isTerminated = false
  }

  private let runtime: any LocalModelRuntime
  private var activeGeneration: ActiveGeneration?
  private var nextGenerationID = 0
  private var isLifecycleLocked = false
  private var lifecycleWaiters: [CheckedContinuation<Void, Never>] = []

  /// Creates the adapter over `runtime`.
  public init(runtime: any LocalModelRuntime) {
    self.runtime = runtime
  }

  public func load(_ model: LLMModelDescriptor) async throws(LLMError) {
    await acquireLifecycleLock()
    defer { releaseLifecycleLock() }
    await stopActiveGeneration()
    do {
      try await runtime.load(model)
    } catch let error as LocalModelRuntimeError {
      switch error {
      case .modelUnavailable:
        throw .modelUnavailable(modelID: model.id)
      default:
        throw .modelLoadFailed(modelID: model.id)
      }
    } catch {
      throw .modelLoadFailed(modelID: model.id)
    }
    modelMetadata = model.metadata
  }

  public func stream(
    prompt: String,
    config: LLMGenerationConfig
  ) async -> AsyncStream<LLMStreamEvent> {
    do {
      try LLMInputLimits.validatePrompt(prompt)
      try config.validate()
    } catch {
      return Self.singleEventStream(.failed(error))
    }
    // Serialized with load/unload and other stream calls: without this, two
    // callers that both suspend in stopActiveGeneration could each install a
    // generation and orphan the first stream (no terminal event).
    await acquireLifecycleLock()
    defer { releaseLifecycleLock() }
    guard let metadata = modelMetadata else {
      return Self.singleEventStream(.failed(.modelNotLoaded))
    }
    await stopActiveGeneration()

    let (stream, continuation) = AsyncStream<LLMStreamEvent>.makeStream()
    nextGenerationID += 1
    let id = nextGenerationID
    let task = Task {
      await self.runGeneration(id: id, prompt: prompt, config: config, metadata: metadata)
    }
    activeGeneration = ActiveGeneration(id: id, continuation: continuation, task: task)
    continuation.onTermination = { [weak self] termination in
      guard case .cancelled = termination, let self else {
        return
      }
      Task { await self.consumerCancelled(id: id) }
    }
    return stream
  }

  public func cancel() async {
    guard let generation = activeGeneration else {
      return
    }
    failGeneration(id: generation.id, error: .cancelled)
    generation.task.cancel()
    await runtime.cancel()
  }

  public func unload() async {
    await acquireLifecycleLock()
    defer { releaseLifecycleLock() }
    await stopActiveGeneration()
    await runtime.unload()
    modelMetadata = nil
  }

  /// Runs one generation and, with a configured timeout, races it against a
  /// timer. The stream's terminal event is emitted by whichever side wins; the
  /// loser is cancelled and drained.
  private func runGeneration(
    id: Int,
    prompt: String,
    config: LLMGenerationConfig,
    metadata: LLMModelMetadata
  ) async {
    if let timeout = config.timeout {
      await withTaskGroup(of: Void.self) { group in
        group.addTask {
          await self.consumeGeneration(
            id: id,
            prompt: prompt,
            config: config,
            metadata: metadata
          )
        }
        group.addTask {
          do {
            try await Task.sleep(for: timeout)
          } catch {
            return
          }
          await self.failGeneration(id: id, error: .timedOut)
        }
        _ = await group.next()
        group.cancelAll()
        for await _ in group {}
      }
    } else {
      await consumeGeneration(id: id, prompt: prompt, config: config, metadata: metadata)
    }
    finishGeneration(id: id)
  }

  /// Consumes the runtime stream, forwarding tokens and mapping outcomes.
  private func consumeGeneration(
    id: Int,
    prompt: String,
    config: LLMGenerationConfig,
    metadata: LLMModelMetadata
  ) async {
    do {
      let chunks = try await runtime.generate(prompt: prompt, config: config)
      for try await chunk in chunks {
        if Task.isCancelled {
          break
        }
        if !chunk.isEmpty {
          emitToken(id: id, text: chunk)
        }
      }
      if Task.isCancelled {
        failGeneration(id: id, error: .cancelled)
      } else {
        completeGeneration(id: id, metadata: metadata, finishReason: .stop)
      }
    } catch is CancellationError {
      failGeneration(id: id, error: .cancelled)
    } catch let error as LocalModelRuntimeError {
      switch error {
      case .cancelled:
        failGeneration(id: id, error: .cancelled)
      case .modelNotLoaded:
        failGeneration(id: id, error: .modelNotLoaded)
      case .outputBudgetExhausted:
        completeGeneration(id: id, metadata: metadata, finishReason: .length)
      case .modelUnavailable, .modelLoadFailed, .generationFailed:
        failGeneration(id: id, error: .generationFailed)
      }
    } catch {
      failGeneration(id: id, error: .generationFailed)
    }
  }

  /// Appends one indexed token unless the stream already terminated.
  private func emitToken(id: Int, text: String) {
    guard var generation = activeGeneration, generation.id == id, !generation.isTerminated
    else {
      return
    }
    let token = LLMToken(text: text, index: generation.nextTokenIndex)
    generation.nextTokenIndex += 1
    generation.continuation.yield(.token(token))
    activeGeneration = generation
  }

  /// Emits the successful terminal event once.
  private func completeGeneration(
    id: Int,
    metadata: LLMModelMetadata,
    finishReason: LLMFinishReason
  ) {
    guard var generation = activeGeneration, generation.id == id, !generation.isTerminated
    else {
      return
    }
    generation.isTerminated = true
    generation.continuation.yield(
      .completed(
        LLMCompletionMetadata(
          modelMetadata: metadata,
          tokenCount: generation.nextTokenIndex,
          finishReason: finishReason
        )))
    generation.continuation.finish()
    activeGeneration = generation
  }

  /// Emits a failure terminal event once.
  private func failGeneration(id: Int, error: LLMError) {
    guard var generation = activeGeneration, generation.id == id, !generation.isTerminated
    else {
      return
    }
    generation.isTerminated = true
    generation.continuation.yield(.failed(error))
    generation.continuation.finish()
    activeGeneration = generation
  }

  /// Forgets the finished generation if it is still the active one.
  private func finishGeneration(id: Int) {
    guard let generation = activeGeneration, generation.id == id else {
      return
    }
    activeGeneration = nil
  }

  /// Cancels and waits for the active generation, if any.
  private func stopActiveGeneration() async {
    guard let generation = activeGeneration else {
      return
    }
    failGeneration(id: generation.id, error: .cancelled)
    generation.task.cancel()
    await runtime.cancel()
    await generation.task.value
  }

  /// Stops generation after the consumer stopped iterating.
  private func consumerCancelled(id: Int) async {
    guard let generation = activeGeneration, generation.id == id, !generation.isTerminated
    else {
      return
    }
    failGeneration(id: id, error: .cancelled)
    generation.task.cancel()
    await runtime.cancel()
  }

  /// Acquires the lifecycle lock.
  ///
  /// Stream creation, model loading and unloading hold it across their
  /// suspension points. Without it, actor reentrancy lets a second caller
  /// install a generation over the first (orphaning its stream) or assign
  /// metadata for a model that is no longer loaded. `cancel()` and
  /// `consumerCancelled(id:)` stay lock-free so they can always unblock a
  /// generation the lock holder is waiting for.
  private func acquireLifecycleLock() async {
    if !isLifecycleLocked {
      isLifecycleLocked = true
      return
    }
    await withCheckedContinuation { continuation in
      lifecycleWaiters.append(continuation)
    }
  }

  /// Releases the lifecycle lock, handing it directly to the next waiter.
  private func releaseLifecycleLock() {
    if lifecycleWaiters.isEmpty {
      isLifecycleLocked = false
    } else {
      lifecycleWaiters.removeFirst().resume()
    }
  }

  /// A stream with exactly one terminal event and no generation behind it.
  private static func singleEventStream(_ event: LLMStreamEvent) -> AsyncStream<LLMStreamEvent> {
    AsyncStream { continuation in
      continuation.yield(event)
      continuation.finish()
    }
  }
}
