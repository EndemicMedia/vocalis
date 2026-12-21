import VocalisContracts

/// One generation request recorded by ``DeterministicStubRuntime``.
public struct StubRuntimeGenerationRequest: Hashable, Sendable {
  /// Prompt exactly as passed.
  public var prompt: String

  /// Configuration exactly as passed.
  public var config: LLMGenerationConfig

  /// Creates a recorded request.
  public init(prompt: String, config: LLMGenerationConfig) {
    self.prompt = prompt
    self.config = config
  }
}

/// Scripted outcome of one ``DeterministicStubRuntime`` generation.
public enum StubRuntimeScript: Hashable, Sendable {
  /// Emit these chunks in order, then end the stream normally.
  case chunks([String])

  /// Emit these chunks in order, then end the stream with `error`.
  case chunksThenFailure([String], LocalModelRuntimeError)

  /// End the stream immediately with `error`.
  case failure(LocalModelRuntimeError)

  /// Wait until ``DeterministicStubRuntime/cancel()`` or
  /// ``DeterministicStubRuntime/unload()`` ends the stream.
  case hang

  /// Emit these chunks in order, then wait until cancelled or unloaded.
  case chunksThenHang([String])
}

/// Deterministic in-process ``LocalModelRuntime`` with no weights.
///
/// It exists so the adapter's streaming, cancellation, timeout, unload and
/// error mapping can be tested without MLX, a tokenizer, a model artifact or
/// the network (NFR-044). It is not a language model: it replays queued
/// scripts. ``loadRequests``, ``generationRequests``, ``cancelCount`` and
/// ``unloadCount`` record calls for assertions.
public actor DeterministicStubRuntime: LocalModelRuntime {
  /// Every successful ``load(_:)`` descriptor, in order.
  public private(set) var loadRequests: [LLMModelDescriptor] = []

  /// Every ``generate(prompt:config:)`` request, in order.
  public private(set) var generationRequests: [StubRuntimeGenerationRequest] = []

  /// Number of ``cancel()`` calls.
  public private(set) var cancelCount = 0

  /// Number of ``unload()`` calls.
  public private(set) var unloadCount = 0

  /// The currently loaded descriptor, or `nil`.
  public private(set) var loadedModel: LLMModelDescriptor?

  private var scripts: [StubRuntimeScript] = []
  private var loadFailures: [LocalModelRuntimeError] = []
  private var hungContinuation: AsyncThrowingStream<String, any Error>.Continuation?
  private var isCancellationHeld = false
  private var cancellationWaiters: [CheckedContinuation<Void, Never>] = []

  /// Creates an empty runtime.
  public init() {}

  /// Test control: makes ``cancel()`` suspend until ``releaseCancellation()``.
  ///
  /// Lets a test force two callers into cancellation at once and prove their
  /// streams are not orphaned.
  public func holdCancellation() {
    isCancellationHeld = true
  }

  /// Test control: resumes every ``cancel()`` waiting on ``holdCancellation()``.
  public func releaseCancellation() {
    isCancellationHeld = false
    let waiters = cancellationWaiters
    cancellationWaiters.removeAll()
    for waiter in waiters {
      waiter.resume()
    }
  }

  /// Queues `script` for the next generation.
  public func enqueue(_ script: StubRuntimeScript) {
    scripts.append(script)
  }

  /// Queues `newScripts` for the next generations, in order.
  public func enqueue(_ newScripts: [StubRuntimeScript]) {
    scripts.append(contentsOf: newScripts)
  }

  /// Queues `error` for the next ``load(_:)`` call.
  public func enqueueLoadFailure(_ error: LocalModelRuntimeError) {
    loadFailures.append(error)
  }

  public func load(_ model: LLMModelDescriptor) async throws {
    if let failure = loadFailures.first {
      loadFailures.removeFirst()
      throw failure
    }
    finishHungContinuation(throwing: CancellationError())
    loadRequests.append(model)
    loadedModel = model
  }

  public func generate(
    prompt: String,
    config: LLMGenerationConfig
  ) async throws -> AsyncThrowingStream<String, any Error> {
    generationRequests.append(StubRuntimeGenerationRequest(prompt: prompt, config: config))
    guard loadedModel != nil else {
      throw LocalModelRuntimeError.modelNotLoaded
    }
    let script = scripts.isEmpty ? StubRuntimeScript.chunks([]) : scripts.removeFirst()
    let (stream, continuation) = AsyncThrowingStream<String, any Error>.makeStream()
    switch script {
    case .chunks(let chunks):
      for chunk in chunks {
        continuation.yield(chunk)
      }
      continuation.finish()
    case .chunksThenFailure(let chunks, let error):
      for chunk in chunks {
        continuation.yield(chunk)
      }
      continuation.finish(throwing: error)
    case .failure(let error):
      continuation.finish(throwing: error)
    case .hang:
      hungContinuation = continuation
    case .chunksThenHang(let chunks):
      for chunk in chunks {
        continuation.yield(chunk)
      }
      hungContinuation = continuation
    }
    return stream
  }

  public func cancel() async {
    cancelCount += 1
    if isCancellationHeld {
      await withCheckedContinuation { continuation in
        cancellationWaiters.append(continuation)
      }
    }
    finishHungContinuation(throwing: CancellationError())
  }

  public func unload() async {
    unloadCount += 1
    finishHungContinuation(throwing: CancellationError())
    loadedModel = nil
  }

  /// Ends a hung stream with `error` and forgets it.
  private func finishHungContinuation(throwing error: any Error) {
    guard let continuation = hungContinuation else {
      return
    }
    hungContinuation = nil
    continuation.finish(throwing: error)
  }
}
