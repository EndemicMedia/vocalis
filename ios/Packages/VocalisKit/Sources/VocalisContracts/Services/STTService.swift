import Foundation

/// One local speech-to-text model adapter (FR-022 to FR-025; V6-T01
/// provisional, see ``AudioCaptureService``).
///
/// UI depends only on these types, never on Core ML (NFR-043, NFR-044).
/// Conformers run off the main thread.
/// - ``load()`` and ``transcribe(_:language:)`` never touch the network.
/// - Errors are content-free ``STTError`` values (NFR-023).
/// - ``cancel()`` (or cancelling the calling task) releases audio and tasks,
///   ends the in-flight call with ``STTError/cancelled`` and delivers no stale
///   result. Calling it while idle is allowed.
/// - Confidence is `nil` unless the adapter has a real signal. Never invent one.
public protocol STTService: AppService {
  var model: STTModelDescriptor { get }

  /// - Throws: ``STTError/modelUnavailable(modelID:)``,
  ///   ``STTError/modelLoadFailed(modelID:)`` or
  ///   ``STTError/insufficientMemory(modelID:)``.
  func load() async throws(STTError)

  /// Transcribes one segment no longer than the model window.
  func transcribe(_ audio: PCMAudio, language: LanguageTag) async throws(STTError) -> STTResult

  func cancel() async

  func unload() async
}

/// What the router needs to know about a model. Registry metadata such as
/// checksums and license belongs to V6-T02.
public struct STTModelDescriptor: Identifiable, Hashable, Sendable, Codable {
  public var id: String
  public var version: String
  public var languages: [LanguageTag]
  public var maximumWindow: TimeInterval

  public init(id: String, version: String, languages: [LanguageTag], maximumWindow: TimeInterval) {
    self.id = id
    self.version = version
    self.languages = languages
    self.maximumWindow = maximumWindow
  }
}

/// A transcript and its provenance.
public struct STTResult: Hashable, Sendable {
  public var transcript: String

  /// Language the model reports, or `nil` when it reports none.
  public var language: LanguageTag?

  /// `nil` when neither the model nor a heuristic provides one.
  public var confidence: STTConfidence?

  public var segments: [STTSegment]
  public var modelID: String
  public var modelVersion: String
  public var audioDuration: TimeInterval
  public var processingDuration: TimeInterval

  /// Why a model other than the primary produced this, or `nil`.
  public var fallbackReason: STTFallbackReason?

  public init(
    transcript: String,
    modelID: String,
    modelVersion: String,
    language: LanguageTag? = nil,
    confidence: STTConfidence? = nil,
    segments: [STTSegment] = [],
    audioDuration: TimeInterval = 0,
    processingDuration: TimeInterval = 0,
    fallbackReason: STTFallbackReason? = nil
  ) {
    self.transcript = transcript
    self.modelID = modelID
    self.modelVersion = modelVersion
    self.language = language
    self.confidence = confidence
    self.segments = segments
    self.audioDuration = audioDuration
    self.processingDuration = processingDuration
    self.fallbackReason = fallbackReason
  }
}

/// A confidence signal and where it came from.
public struct STTConfidence: Hashable, Sendable {
  public enum Source: String, Hashable, Sendable {
    case model
    case heuristic
  }

  /// From 0 to 1.
  public var value: Double
  public var source: Source

  public init(value: Double, source: Source) {
    self.value = value
    self.source = source
  }
}

/// Timed part of a transcript, in seconds from the start of the audio.
public struct STTSegment: Hashable, Sendable {
  public var text: String
  public var startTime: TimeInterval
  public var endTime: TimeInterval

  public init(text: String, startTime: TimeInterval, endTime: TimeInterval) {
    self.text = text
    self.startTime = startTime
    self.endTime = endTime
  }
}

/// Content-free reason a fallback model ran.
public enum STTFallbackReason: String, Hashable, Sendable, Codable, CaseIterable {
  case modelUnavailable = "model-unavailable"
  case modelLoadFailed = "model-load-failed"
  case insufficientMemory = "insufficient-memory"
  case transcriptionFailed = "transcription-failed"
  case timedOut = "timed-out"
  case unsupportedLanguage = "unsupported-language"
  case lowConfidence = "low-confidence"
  case userRequested = "user-requested"
}

/// Content-free speech-to-text failures.
public enum STTError: Error, Hashable, Sendable {
  case modelUnavailable(modelID: String)
  case modelLoadFailed(modelID: String)
  case insufficientMemory(modelID: String)
  case unsupportedLanguage(LanguageTag)
  /// The model detected another language; never accept this silently.
  case languageMismatch(expected: LanguageTag, detected: LanguageTag)
  case noSpeech
  case cancelled
  case timedOut
  case transcriptionFailed
  /// Nothing can transcribe: offer text input and the phrase bank.
  case noUsableModel
}
