import Foundation

/// Local text generation with explicit lifecycle, cancellation and model
/// metadata (FR-031, FR-033; frozen in V4-T01).
///
/// UI, prompt logic, the parser and guardrails depend only on this protocol
/// and the value types in this file, never on MLX, Core ML, a tokenizer or any
/// concrete adapter type (NFR-043, NFR-044). The adapter in `VocalisAI` owns
/// those imports; `VocalisTestSupport` provides a deterministic fake.
///
/// Conformers are actors or other `Sendable` types. Rules every conformer
/// follows:
/// - **Lifecycle.** ``load(_:)`` prepares one model and replaces any loaded
///   one; ``unload()`` releases it. Both cancel active generation first.
///   ``modelMetadata`` is the metadata of the loaded model, or `nil` when
///   nothing is loaded. Loading and unloading never touch the network.
/// - **Streaming.** ``stream(prompt:config:)`` validates the prompt and
///   configuration first, then returns a stream of ``LLMStreamEvent`` values.
///   Text arrives as ``LLMStreamEvent/token(_:)`` values in order, with
///   ``LLMToken/index`` counting from 0, followed by exactly one terminal
///   event: ``LLMStreamEvent/completed(_:)`` on success or
///   ``LLMStreamEvent/failed(_:)`` on failure. No token follows a terminal
///   event.
/// - **Typed, content-free errors.** Failures are ``LLMError`` values that
///   never carry prompt or generated text (NFR-023), so they can be logged or
///   shown as a fallback category.
/// - **Cancellation.** ``cancel()`` stops active generation; its stream
///   delivers ``LLMStreamEvent/failed(_:)`` with ``LLMError/cancelled`` and
///   finishes. Cancelling the consuming task has the same effect and never
///   delivers a stale token afterwards (NFR-013). Calling `cancel()` with
///   nothing running is allowed.
/// - **Timeout.** When ``LLMGenerationConfig/timeout`` is set and generation
///   exceeds it, the stream ends with ``LLMError/timedOut``.
public protocol LLMService: AppService {
  /// Metadata of the loaded model, or `nil` when none is loaded.
  var modelMetadata: LLMModelMetadata? { get async }

  /// Loads `model`, replacing any loaded model.
  ///
  /// - Throws: ``LLMError/modelLoadFailed(modelID:)`` when the local artifact
  ///   cannot be prepared.
  func load(_ model: LLMModelDescriptor) async throws(LLMError)

  /// Starts one generation and returns its event stream.
  ///
  /// An invalid prompt or configuration returns a stream whose only event is
  /// ``LLMStreamEvent/failed(_:)``; it never starts generation.
  func stream(prompt: String, config: LLMGenerationConfig) async -> AsyncStream<LLMStreamEvent>

  /// Stops active generation. The active stream ends with
  /// ``LLMError/cancelled``. Does not unload the model.
  func cancel() async

  /// Releases the loaded model and cancels active generation.
  func unload() async
}

/// What a stream from ``LLMService/stream(prompt:config:)`` delivers.
///
/// The stream is `AsyncStream` rather than `AsyncThrowingStream` so failures
/// stay typed: a terminal ``failed(_:)`` carries the ``LLMError`` instead of
/// an untyped thrown error.
public enum LLMStreamEvent: Hashable, Sendable {
  /// One generated text chunk.
  case token(LLMToken)

  /// Generation finished normally. Always the last event of a successful
  /// stream.
  case completed(LLMCompletionMetadata)

  /// Generation failed, timed out or was cancelled. Always the last event.
  case failed(LLMError)
}

/// One streamed text chunk.
public struct LLMToken: Hashable, Sendable {
  /// Chunk text as produced by the model. Concatenating the chunks of a
  /// stream in order gives the raw model output.
  public var text: String

  /// Zero-based position in the stream.
  public var index: Int

  /// Creates a token.
  public init(text: String, index: Int) {
    self.text = text
    self.index = index
  }
}

/// Summary of a finished generation, attached to
/// ``LLMStreamEvent/completed(_:)``.
public struct LLMCompletionMetadata: Hashable, Sendable {
  /// Metadata of the model that generated the text.
  public var modelMetadata: LLMModelMetadata?

  /// Number of text chunks delivered.
  public var tokenCount: Int

  /// Why generation ended.
  public var finishReason: LLMFinishReason

  /// Creates the summary.
  public init(
    modelMetadata: LLMModelMetadata?,
    tokenCount: Int,
    finishReason: LLMFinishReason
  ) {
    self.modelMetadata = modelMetadata
    self.tokenCount = tokenCount
    self.finishReason = finishReason
  }
}

/// Why a generation ended.
public enum LLMFinishReason: String, Hashable, Sendable, Codable, CaseIterable {
  /// The model reached a natural stop or a stop sequence.
  case stop

  /// The output token budget was exhausted.
  case length

  /// Generation was cancelled.
  case cancelled

  /// Generation failed; adapters normally emit
  /// ``LLMStreamEvent/failed(_:)`` instead.
  case failed
}

/// One generation request's sampling settings and limits.
///
/// Validation is deterministic and happens before generation starts.
public struct LLMGenerationConfig: Hashable, Sendable {
  /// Lowest accepted temperature.
  public static let minimumTemperature = 0.0

  /// Highest accepted temperature.
  public static let maximumTemperature = 2.0

  /// Default output token budget for fragment expansion.
  public static let defaultMaxTokens = 256

  /// Output token budget, 1 or greater.
  public var maxTokens: Int

  /// Sampling temperature from ``minimumTemperature`` to
  /// ``maximumTemperature``.
  public var temperature: Double

  /// Nucleus sampling probability from 0 to 1.
  public var topP: Double

  /// Sequences that end generation when produced.
  public var stopSequences: [String]

  /// Optional wall-clock limit; `nil` waits for the model or cancellation.
  public var timeout: Duration?

  /// Creates a configuration.
  public init(
    maxTokens: Int = LLMGenerationConfig.defaultMaxTokens,
    temperature: Double = 0.2,
    topP: Double = 0.9,
    stopSequences: [String] = [],
    timeout: Duration? = nil
  ) {
    self.maxTokens = maxTokens
    self.temperature = temperature
    self.topP = topP
    self.stopSequences = stopSequences
    self.timeout = timeout
  }

  /// Checks every field.
  ///
  /// - Throws: ``LLMError/invalidConfiguration`` when the token budget is
  ///   below 1, temperature or `topP` is outside its range or not finite, a
  ///   stop sequence is empty or too long, or the timeout is not positive.
  public func validate() throws(LLMError) {
    guard maxTokens >= 1, maxTokens <= 4_096 else {
      throw .invalidConfiguration
    }
    guard temperature.isFinite,
      (Self.minimumTemperature...Self.maximumTemperature).contains(temperature)
    else {
      throw .invalidConfiguration
    }
    guard topP.isFinite, (0.0...1.0).contains(topP) else {
      throw .invalidConfiguration
    }
    guard stopSequences.count <= 8 else {
      throw .invalidConfiguration
    }
    let hasInvalidStop = stopSequences.contains { sequence in
      sequence.isEmpty || sequence.count > 64
    }
    guard !hasInvalidStop else {
      throw .invalidConfiguration
    }
    if let timeout {
      guard timeout > .zero else {
        throw .invalidConfiguration
      }
    }
  }
}

/// Prompt limits the contract enforces before any generation.
public enum LLMInputLimits {
  /// Longest accepted prompt in characters (grapheme clusters). The prompt
  /// builder in `VocalisAI` keeps a smaller working budget.
  public static let maximumPromptLength = 12_000

  /// Checks `prompt` against the contract rule without trimming it.
  ///
  /// - Throws: ``LLMError/emptyPrompt`` when `prompt` is empty or only
  ///   whitespace and newlines; ``LLMError/promptTooLong(limit:)`` above
  ///   ``maximumPromptLength``.
  public static func validatePrompt(_ prompt: String) throws(LLMError) {
    guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw .emptyPrompt
    }
    guard prompt.count <= maximumPromptLength else {
      throw .promptTooLong(limit: maximumPromptLength)
    }
  }
}

/// What a model is, for loading and for the model manager.
///
/// A pure value type: `runtimeIdentifier` is an opaque label such as
/// `mlx-swift` or `coreml-llm`, never an imported runtime type.
public struct LLMModelDescriptor: Identifiable, Hashable, Sendable, Codable {
  /// Identity, name, version, quantization and runtime label.
  public var metadata: LLMModelMetadata

  /// Languages the model is evaluated for, in display order.
  public var languages: [LanguageTag]

  /// Rough resident memory when loaded, for device gating.
  public var estimatedMemoryBytes: Int?

  /// Stable model identity.
  public var id: String {
    metadata.id
  }

  /// Creates a descriptor.
  public init(
    metadata: LLMModelMetadata,
    languages: [LanguageTag] = LanguageTag.mvpLanguages,
    estimatedMemoryBytes: Int? = nil
  ) {
    self.metadata = metadata
    self.languages = languages
    self.estimatedMemoryBytes = estimatedMemoryBytes
  }
}

/// Provenance of generated text: which local model produced it.
///
/// Recorded with candidates and history entries. No content, no file paths and
/// no runtime types, so it is safe to persist and to include in diagnostics.
public struct LLMModelMetadata: Identifiable, Hashable, Sendable, Codable {
  /// Stable model identity, for example `qwen3-1.7b-4bit`.
  public var id: String

  /// Name shown in settings and diagnostics.
  public var displayName: String

  /// Model version or revision label.
  public var version: String

  /// Quantization label, for example `4-bit` or `int8`, or `nil` when unknown.
  public var quantization: String?

  /// Opaque runtime label (`mlx-swift`, `coreml-llm`, ...), or `nil`.
  public var runtimeIdentifier: String?

  /// Context window in tokens when known.
  public var contextWindowTokens: Int?

  /// Creates metadata.
  public init(
    id: String,
    displayName: String,
    version: String,
    quantization: String? = nil,
    runtimeIdentifier: String? = nil,
    contextWindowTokens: Int? = nil
  ) {
    self.id = id
    self.displayName = displayName
    self.version = version
    self.quantization = quantization
    self.runtimeIdentifier = runtimeIdentifier
    self.contextWindowTokens = contextWindowTokens
  }
}

/// Every failure an ``LLMService`` reports (NFR-013).
///
/// Cases carry model identifiers and limits only, never prompt or generated
/// text, so an error or its ``code`` can be logged or shown as a fallback
/// category without leaking content (NFR-023).
public enum LLMError: Error, Hashable, Sendable, Codable {
  /// Generation was requested before a model was loaded.
  case modelNotLoaded

  /// No usable local artifact exists for `modelID`.
  case modelUnavailable(modelID: String)

  /// The local artifact for `modelID` exists but could not be prepared.
  case modelLoadFailed(modelID: String)

  /// The prompt is empty or only whitespace. Nothing was generated.
  case emptyPrompt

  /// The prompt is longer than `limit` characters. Nothing was generated.
  case promptTooLong(limit: Int)

  /// A sampling setting or the timeout is outside its accepted range.
  case invalidConfiguration

  /// Generation was cancelled by ``LLMService/cancel()`` or task
  /// cancellation.
  case cancelled

  /// Generation exceeded ``LLMGenerationConfig/timeout``.
  case timedOut

  /// The runtime failed while generating.
  case generationFailed

  /// Stable content-free diagnostics code for logs and test assertions.
  public var code: String {
    switch self {
    case .modelNotLoaded:
      "model-not-loaded"
    case .modelUnavailable:
      "model-unavailable"
    case .modelLoadFailed:
      "model-load-failed"
    case .emptyPrompt:
      "empty-prompt"
    case .promptTooLong:
      "prompt-too-long"
    case .invalidConfiguration:
      "invalid-configuration"
    case .cancelled:
      "cancelled"
    case .timedOut:
      "timed-out"
    case .generationFailed:
      "generation-failed"
    }
  }
}
