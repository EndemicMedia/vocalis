#if DEBUG
  import Foundation
  import VocalisContracts

  /// One generation call a ``FakeLLMService`` started.
  public struct FakeLLMGenerationRequest: Hashable, Sendable {
    /// Prompt exactly as passed.
    public var prompt: String

    /// Configuration exactly as passed.
    public var config: LLMGenerationConfig
  }

  /// One step in a scripted ``FakeLLMResponse/script(_:)`` stream.
  public enum FakeLLMStreamStep: Hashable, Sendable {
    /// Emit one text chunk.
    case token(String)

    /// Suspend for `duration` before the next step. Ended early by
    /// ``FakeLLMService/cancel()``, ``FakeLLMService/unload()``,
    /// ``FakeLLMService/reset()`` or task cancellation.
    case delay(Duration)

    /// Emit ``LLMStreamEvent/failed(_:)`` with `error` and finish. Later steps
    /// are ignored.
    case failure(LLMError)
  }

  /// One scripted outcome for a ``FakeLLMService`` stream.
  public enum FakeLLMResponse: Hashable, Sendable {
    /// Emit these text chunks in order, then
    /// ``LLMStreamEvent/completed(_:)``.
    case tokens([String])

    /// Emit these text chunks in order, then wait until
    /// ``FakeLLMService/cancel()`` or task cancellation, then emit
    /// ``LLMStreamEvent/failed(_:)`` with ``LLMError/cancelled``. Models a
    /// cancel mid-generation with no stale token afterwards.
    case tokensThenHang([String])

    /// Run `steps` asynchronously: tokens, delays and an optional typed failure,
    /// then a terminal event. Cancellation ends the stream with
    /// ``LLMError/cancelled``.
    case script([FakeLLMStreamStep])

    /// Emit ``LLMStreamEvent/failed(_:)`` with `error` and finish.
    case failure(LLMError)

    /// Wait until ``FakeLLMService/cancel()`` or task cancellation, then emit
    /// ``LLMStreamEvent/failed(_:)`` with ``LLMError/cancelled``.
    case hang
  }

  extension FakeLLMResponse {
    /// Scripts `chunks` in order with `delay` between consecutive tokens.
    public static func delayedTokens(_ chunks: [String], delay: Duration) -> FakeLLMResponse {
      var steps: [FakeLLMStreamStep] = []
      for (index, chunk) in chunks.enumerated() {
        if index > 0 {
          steps.append(.delay(delay))
        }
        steps.append(.token(chunk))
      }
      return .script(steps)
    }
  }

  /// Deterministic fake for the ``LLMService`` contract (V4-T01, extended in
  /// V4-T07).
  ///
  /// No model, tokenizer or network is touched. Each ``stream(prompt:config:)``
  /// call validates the prompt and configuration through the shared contract
  /// helpers, consumes the next scripted ``FakeLLMResponse`` (FIFO) and returns
  /// an ``AsyncStream`` of ``LLMStreamEvent`` values. Without a scripted
  /// response it emits no tokens and completes.
  ///
  /// Scripts cover valid token streams, tokens with delays
  /// (``FakeLLMResponse/script(_:)``, ``FakeLLMResponse/delayedTokens(_:delay:)``),
  /// malformed or partial raw output (streamed verbatim as tokens), typed
  /// failures including timeout, and cancellation with or without prior tokens
  /// (``FakeLLMResponse/hang``, ``FakeLLMResponse/tokensThenHang(_:)``).
  /// ``cancel()``, ``unload()``, ``load(_:)`` and ``reset()`` end an active
  /// script with ``LLMError/cancelled`` and never deliver a stale token
  /// afterwards.
  ///
  /// Observation: ``loadRequests``, ``generationRequests``, ``cancelCount``,
  /// ``unloadCount`` and ``pendingResponseCount`` record calls in order;
  /// ``modelMetadata`` is the loaded model. ``reset()`` clears scripts and logs
  /// without touching ``origin``.
  public actor FakeLLMService: LLMService {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Metadata of the loaded model, or `nil`.
    public private(set) var modelMetadata: LLMModelMetadata?

    /// Every successful ``load(_:)`` descriptor, in order.
    public private(set) var loadRequests: [LLMModelDescriptor] = []

    /// Every generation that passed validation, in order.
    public private(set) var generationRequests: [FakeLLMGenerationRequest] = []

    /// Number of ``cancel()`` calls.
    public private(set) var cancelCount = 0

    /// Number of ``unload()`` calls.
    public private(set) var unloadCount = 0

    /// Number of queued scripted responses not consumed by a stream yet.
    public var pendingResponseCount: Int {
      responses.count
    }

    private var responses: [FakeLLMResponse] = []
    private var loadFailures: [LLMError] = []
    private var hangContinuation: AsyncStream<LLMStreamEvent>.Continuation?
    private var hangID: UUID?
    private var scriptTask: Task<Void, Never>?

    /// Creates the fake, optionally with a model already loaded.
    public init(modelMetadata: LLMModelMetadata? = nil) {
      self.modelMetadata = modelMetadata
    }

    /// Queues `response` for the next generation.
    public func enqueue(_ response: FakeLLMResponse) {
      responses.append(response)
    }

    /// Queues `responses` for the next generations, in order.
    public func enqueue(_ newResponses: [FakeLLMResponse]) {
      responses.append(contentsOf: newResponses)
    }

    /// Queues `error` for the next ``load(_:)`` call.
    public func enqueueLoadFailure(_ error: LLMError) {
      loadFailures.append(error)
    }

    /// Queues `text` as one raw output chunk for the next generation.
    public func enqueueRawOutput(_ text: String) {
      responses.append(.tokens([text]))
    }

    /// Clears scripts and logs and unloads the model.
    public func reset() {
      responses.removeAll()
      loadFailures.removeAll()
      loadRequests.removeAll()
      generationRequests.removeAll()
      cancelCount = 0
      unloadCount = 0
      modelMetadata = nil
      finishHang()
      cancelScript()
    }

    public func load(_ model: LLMModelDescriptor) async throws(LLMError) {
      if let failure = loadFailures.first {
        loadFailures.removeFirst()
        throw failure
      }
      finishHang()
      cancelScript()
      loadRequests.append(model)
      modelMetadata = model.metadata
    }

    public func stream(prompt: String, config: LLMGenerationConfig) async -> AsyncStream<
      LLMStreamEvent
    > {
      let (stream, continuation) = AsyncStream<LLMStreamEvent>.makeStream()
      do {
        try LLMInputLimits.validatePrompt(prompt)
        try config.validate()
      } catch {
        continuation.yield(.failed(error))
        continuation.finish()
        return stream
      }
      generationRequests.append(FakeLLMGenerationRequest(prompt: prompt, config: config))
      guard modelMetadata != nil else {
        continuation.yield(.failed(.modelNotLoaded))
        continuation.finish()
        return stream
      }
      let response = responses.isEmpty ? FakeLLMResponse.tokens([]) : responses.removeFirst()
      switch response {
      case .tokens(let chunks):
        for (index, chunk) in chunks.enumerated() {
          continuation.yield(.token(LLMToken(text: chunk, index: index)))
        }
        continuation.yield(
          .completed(
            LLMCompletionMetadata(
              modelMetadata: modelMetadata,
              tokenCount: chunks.count,
              finishReason: .stop
            )))
        continuation.finish()
      case .tokensThenHang(let chunks):
        for (index, chunk) in chunks.enumerated() {
          continuation.yield(.token(LLMToken(text: chunk, index: index)))
        }
        holdHang(continuation)
      case .script(let steps):
        let metadata = modelMetadata
        scriptTask?.cancel()
        let cancellation = ScriptCancellation()
        continuation.onTermination = { _ in
          Task { await cancellation.cancel() }
        }
        let task = Task {
          var tokenIndex = 0
          stepLoop: for step in steps {
            if Task.isCancelled {
              break
            }
            switch step {
            case .token(let text):
              continuation.yield(.token(LLMToken(text: text, index: tokenIndex)))
              tokenIndex += 1
            case .delay(let duration):
              if duration > .zero {
                do {
                  try await Task.sleep(for: duration)
                } catch {
                  break stepLoop
                }
              }
            case .failure(let error):
              continuation.yield(.failed(error))
              continuation.finish()
              return
            }
          }
          if Task.isCancelled {
            continuation.yield(.failed(.cancelled))
          } else {
            continuation.yield(
              .completed(
                LLMCompletionMetadata(
                  modelMetadata: metadata,
                  tokenCount: tokenIndex,
                  finishReason: .stop
                )))
          }
          continuation.finish()
        }
        scriptTask = task
        await cancellation.store(task)
      case .failure(let error):
        continuation.yield(.failed(error))
        continuation.finish()
      case .hang:
        holdHang(continuation)
      }
      return stream
    }

    public func cancel() async {
      cancelCount += 1
      finishHang()
      cancelScript()
    }

    public func unload() async {
      unloadCount += 1
      finishHang()
      cancelScript()
      modelMetadata = nil
    }

    /// Ends a hung stream with ``LLMError/cancelled`` and finishes it.
    private func finishHang() {
      guard let continuation = hangContinuation else {
        return
      }
      hangContinuation = nil
      hangID = nil
      continuation.yield(.failed(.cancelled))
      continuation.finish()
    }

    /// Stores `continuation` as the active hang and clears it when the
    /// consuming task goes away.
    private func holdHang(_ continuation: AsyncStream<LLMStreamEvent>.Continuation) {
      let id = UUID()
      hangID = id
      hangContinuation = continuation
      continuation.onTermination = { [weak self] _ in
        Task { await self?.clearHang(id: id) }
      }
    }

    /// Drops the active hang if `id` is still the current one.
    private func clearHang(id: UUID) {
      guard hangID == id else {
        return
      }
      hangID = nil
      hangContinuation = nil
    }

    /// Cancels an active scripted stream; its task emits the terminal
    /// ``LLMError/cancelled`` event.
    private func cancelScript() {
      scriptTask?.cancel()
      scriptTask = nil
    }
  }

  /// Handle letting one stream's termination handler cancel its own script
  /// task, so consumer cancellation cannot leave a long delay running.
  private actor ScriptCancellation {
    private var task: Task<Void, Never>?

    func store(_ task: Task<Void, Never>) {
      self.task = task
    }

    func cancel() {
      task?.cancel()
      task = nil
    }
  }
#endif
