import Foundation
import VocalisContracts

/// One generation call a ``FakeLLMService`` started.
public struct FakeLLMGenerationRequest: Hashable, Sendable {
  /// Prompt exactly as passed.
  public var prompt: String

  /// Configuration exactly as passed.
  public var config: LLMGenerationConfig
}

/// One scripted outcome for a ``FakeLLMService`` stream.
public enum FakeLLMResponse: Hashable, Sendable {
  /// Emit these text chunks in order, then
  /// ``LLMStreamEvent/completed(_:)``.
  case tokens([String])

  /// Emit ``LLMStreamEvent/failed(_:)`` with `error` and finish.
  case failure(LLMError)

  /// Wait until ``FakeLLMService/cancel()`` or task cancellation, then emit
  /// ``LLMStreamEvent/failed(_:)`` with ``LLMError/cancelled``.
  case hang
}

/// Deterministic fake for the ``LLMService`` contract (V4-T01).
///
/// No model, tokenizer or network is touched. Each ``stream(prompt:config:)``
/// call validates the prompt and configuration through the shared contract
/// helpers, consumes the next scripted ``FakeLLMResponse`` (FIFO) and returns
/// an ``AsyncStream`` of ``LLMStreamEvent`` values. Without a scripted
/// response it emits no tokens and completes.
///
/// Observation: ``loadRequests``, ``generationRequests``, ``cancelCount`` and
/// ``unloadCount`` record calls in order; ``modelMetadata`` is the loaded
/// model. ``reset()`` clears scripts and logs without touching ``origin``.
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

  private var responses: [FakeLLMResponse] = []
  private var loadFailures: [LLMError] = []
  private var hangContinuation: AsyncStream<LLMStreamEvent>.Continuation?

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
  }

  public func load(_ model: LLMModelDescriptor) async throws(LLMError) {
    if let failure = loadFailures.first {
      loadFailures.removeFirst()
      throw failure
    }
    finishHang()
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
    case .failure(let error):
      continuation.yield(.failed(error))
      continuation.finish()
    case .hang:
      hangContinuation = continuation
    }
    return stream
  }

  public func cancel() async {
    cancelCount += 1
    finishHang()
  }

  public func unload() async {
    unloadCount += 1
    finishHang()
    modelMetadata = nil
  }

  /// Ends a hung stream with ``LLMError/cancelled`` and finishes it.
  private func finishHang() {
    guard let continuation = hangContinuation else {
      return
    }
    continuation.yield(.failed(.cancelled))
    continuation.finish()
    hangContinuation = nil
  }
}
