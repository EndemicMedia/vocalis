#if DEBUG
  import Foundation
  import VocalisContracts

  /// One scripted outcome for a ``FakeExpansionService`` call.
  public enum FakeExpansionResponse: Hashable, Sendable {
    /// Return these candidates as a complete result.
    case candidates([Candidate])

    /// Return these candidates with ``ExpansionResult/isPartial`` `true`.
    case partial([Candidate])

    /// Throw `error`.
    case failure(ExpansionError)

    /// Wait until ``FakeExpansionService/cancel()`` or task cancellation, then
    /// throw ``ExpansionError/cancelled``.
    case hang
  }

  /// Deterministic fake for the ``ExpansionService`` contract (V4-T01).
  ///
  /// No LLM, parser or guardrail runs. Each ``expand(_:)`` call validates the
  /// request through ``ExpansionRequest/validate()``, records it, consumes the
  /// next scripted ``FakeExpansionResponse`` (FIFO) and returns its result. The
  /// configured ``modelMetadata`` is attached to every successful result.
  ///
  /// Observation: ``requests`` and ``cancelCount`` record calls in order.
  /// ``reset()`` clears scripts and logs.
  public actor FakeExpansionService: ExpansionService {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Every request that passed validation, in order.
    public private(set) var requests: [ExpansionRequest] = []

    /// Number of ``cancel()`` calls.
    public private(set) var cancelCount = 0

    /// Model metadata attached to successful results, or `nil`.
    public private(set) var modelMetadata: LLMModelMetadata?

    private var responses: [FakeExpansionResponse] = []
    private var hangContinuation: AsyncStream<Void>.Continuation?

    /// Creates the fake.
    ///
    /// - Parameters:
    ///   - modelMetadata: Metadata attached to successful results.
    ///   - responses: Scripted outcomes queued in order, as if each had been
    ///     passed to ``enqueue(_:)``. UI-test wiring uses this to seed the whole
    ///     launch script at once.
    public init(
      modelMetadata: LLMModelMetadata? = nil,
      responses: [FakeExpansionResponse] = []
    ) {
      self.modelMetadata = modelMetadata
      self.responses = responses
    }

    /// Sets the metadata attached to later successful results.
    public func setModelMetadata(_ metadata: LLMModelMetadata?) {
      modelMetadata = metadata
    }

    /// Queues `response` for the next call.
    public func enqueue(_ response: FakeExpansionResponse) {
      responses.append(response)
    }

    /// Queues `newResponses` in order.
    public func enqueue(_ newResponses: [FakeExpansionResponse]) {
      responses.append(contentsOf: newResponses)
    }

    /// Clears scripts and logs.
    public func reset() {
      responses.removeAll()
      requests.removeAll()
      cancelCount = 0
      modelMetadata = nil
      finishHang()
    }

    public func expand(_ request: ExpansionRequest) async throws(ExpansionError) -> ExpansionResult
    {
      try request.validate()
      requests.append(request)
      let response =
        responses.isEmpty ? FakeExpansionResponse.candidates([]) : responses.removeFirst()
      switch response {
      case .candidates(let candidates):
        return ExpansionResult(candidates: candidates, modelMetadata: modelMetadata)
      case .partial(let candidates):
        return ExpansionResult(
          candidates: candidates, modelMetadata: modelMetadata, isPartial: true)
      case .failure(let error):
        throw error
      case .hang:
        let (waiter, continuation) = AsyncStream<Void>.makeStream()
        hangContinuation = continuation
        for await _ in waiter {}
        hangContinuation = nil
        throw .cancelled
      }
    }

    public func cancel() async {
      cancelCount += 1
      finishHang()
    }

    /// Ends a hung call so it throws ``ExpansionError/cancelled``.
    private func finishHang() {
      hangContinuation?.yield()
      hangContinuation?.finish()
      hangContinuation = nil
    }
  }
#endif
