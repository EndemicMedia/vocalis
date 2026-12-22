import Foundation

/// Chooses a model and falls back visibly (FR-016, FR-026; V6-T01
/// provisional, see ``AudioCaptureService``).
///
/// Conformers follow the ``STTService`` privacy and cancellation rules.
/// - A result from any model but the primary carries
///   ``STTResult/fallbackReason``.
/// - When no model is usable they throw ``STTError/noUsableModel``.
/// - Wrong-language drift throws ``STTError/languageMismatch(expected:detected:)``.
public protocol STTRouter: AppService {
  func transcribe(_ request: STTRequest) async throws(STTError) -> STTResult

  /// Cancels the in-flight call and releases its audio and tasks.
  func cancel() async
}

/// One routed transcription.
public struct STTRequest: Hashable, Sendable {
  public var audio: PCMAudio
  public var language: LanguageTag
  public var mode: STTMode

  /// `false` when the user disabled the large accuracy model.
  public var allowsAccuracyFallback: Bool

  /// Models to skip, for a user-requested fallback from transcript review.
  public var excludedModelIDs: Set<String>

  public init(
    audio: PCMAudio,
    language: LanguageTag,
    mode: STTMode = .standard,
    allowsAccuracyFallback: Bool = true,
    excludedModelIDs: Set<String> = []
  ) {
    self.audio = audio
    self.language = language
    self.mode = mode
    self.allowsAccuracyFallback = allowsAccuracyFallback
    self.excludedModelIDs = excludedModelIDs
  }
}

/// Routing preference.
public enum STTMode: String, Hashable, Sendable, CaseIterable {
  case standard
  case urgent
  case englishOnly
  case lowPower
}
