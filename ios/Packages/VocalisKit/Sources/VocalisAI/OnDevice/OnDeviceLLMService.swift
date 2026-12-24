import VocalisContracts

/// ``LLMService`` over the on-device system model, so that rephrasing runs
/// through ``LocalExpansionService`` and its guardrails unchanged.
///
/// The model answers in one piece, delivered as a single token. A refusal is
/// delivered as an empty answer: the expansion then reports no candidates and
/// the user's own words stay.
public actor OnDeviceLLMService: LLMService {
  public nonisolated var origin: ServiceOrigin { .live }

  static let metadata = LLMModelMetadata(
    id: "apple.system-language-model",
    displayName: "Apple on-device model",
    version: "system",
    runtimeIdentifier: "foundation-models",
    contextWindowTokens: 4_096)

  private static let instructions =
    "Follow the task in the message exactly. Reply with the JSON object it asks for "
    + "and nothing else."

  private let generator: any OnDeviceTextGenerating
  private var active: Task<Void, Never>?

  public init(generator: any OnDeviceTextGenerating) {
    self.generator = generator
  }

  public var modelMetadata: LLMModelMetadata? {
    generator.availability(for: nil).isAvailable ? Self.metadata : nil
  }

  /// There is one system model and the OS loads it; this only checks it.
  public func load(_ model: LLMModelDescriptor) async throws(LLMError) {
    active?.cancel()
    guard generator.availability(for: nil).isAvailable else {
      throw .modelLoadFailed(modelID: model.id)
    }
  }

  public func stream(prompt: String, config: LLMGenerationConfig) async
    -> AsyncStream<LLMStreamEvent>
  {
    active?.cancel()
    let (stream, continuation) = AsyncStream.makeStream(of: LLMStreamEvent.self)
    do {
      try LLMInputLimits.validatePrompt(prompt)
      try config.validate()
      guard generator.availability(for: nil).isAvailable else {
        throw LLMError.modelUnavailable(modelID: Self.metadata.id)
      }
    } catch {
      continuation.yield(.failed(error as? LLMError ?? .generationFailed))
      continuation.finish()
      return stream
    }

    let request = OnDeviceTextRequest(
      instructions: Self.instructions, prompt: prompt,
      maximumTokens: config.maxTokens, temperature: config.temperature)
    let generator = generator
    let timeout = config.timeout
    let task = Task {
      defer { continuation.finish() }
      var text = ""
      do {
        text = try await generator.generate(request, timeout: timeout)
      } catch OnDeviceTextError.refused {
        text = ""
      } catch {
        continuation.yield(.failed(Self.llmError(for: error)))
        return
      }
      guard !Task.isCancelled else {
        continuation.yield(.failed(.cancelled))
        return
      }
      if !text.isEmpty {
        continuation.yield(.token(LLMToken(text: text, index: 0)))
      }
      continuation.yield(
        .completed(
          LLMCompletionMetadata(
            modelMetadata: Self.metadata, tokenCount: text.isEmpty ? 0 : 1, finishReason: .stop)))
    }
    continuation.onTermination = { _ in task.cancel() }
    active = task
    return stream
  }

  public func cancel() async {
    active?.cancel()
    active = nil
  }

  public func unload() async {
    await cancel()
  }

  private static func llmError(for error: any Error) -> LLMError {
    if error is CancellationError { return .cancelled }
    switch error as? OnDeviceTextError {
    case .unavailable: return .modelUnavailable(modelID: metadata.id)
    case .timedOut: return .timedOut
    case .tooLong: return .promptTooLong(limit: LLMInputLimits.maximumPromptLength)
    case .refused, .failed, nil: return .generationFailed
    }
  }
}
