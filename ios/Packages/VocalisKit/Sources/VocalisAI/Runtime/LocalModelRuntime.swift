import VocalisContracts

/// Failures a ``LocalModelRuntime`` reports to the adapter.
///
/// Content-free by construction: cases never carry prompt or generated text,
/// so they can be logged or mapped to ``LLMError`` without leaking content
/// (NFR-023).
public enum LocalModelRuntimeError: Error, Hashable, Sendable {
  /// Generation was requested before a model was loaded.
  case modelNotLoaded

  /// No usable local artifact exists for the requested model.
  case modelUnavailable

  /// The local artifact exists but could not be prepared.
  case modelLoadFailed

  /// The inference engine failed while generating.
  case generationFailed

  /// The output token budget was exhausted.
  case outputBudgetExhausted

  /// Generation was cancelled.
  case cancelled
}

/// Seam between ``LocalLLMService`` and one concrete local inference engine.
///
/// The adapter and its tests depend only on this protocol. MLX Swift or Core ML
/// types stay inside the conforming runtime (NFR-043); the contracts module
/// never sees them. A real runtime is wired by A0 once the MLX package
/// dependency lands (see the V4-T02 evidence file).
///
/// Implementations are local-only: they never download a model and never use
/// the network for inference. They must honour task cancellation by ending the
/// generation stream promptly.
public protocol LocalModelRuntime: Sendable {
  /// Prepares `model`, replacing any loaded model.
  func load(_ model: LLMModelDescriptor) async throws

  /// Starts one generation and returns its text chunks in order.
  ///
  /// The stream ends on completion, on failure or when cancelled. A runtime
  /// throws ``LocalModelRuntimeError/outputBudgetExhausted`` when the output
  /// token budget is reached.
  func generate(
    prompt: String,
    config: LLMGenerationConfig
  ) async throws -> AsyncThrowingStream<String, any Error>

  /// Stops active generation; the active stream ends with an error.
  func cancel() async

  /// Releases the loaded model.
  func unload() async
}
