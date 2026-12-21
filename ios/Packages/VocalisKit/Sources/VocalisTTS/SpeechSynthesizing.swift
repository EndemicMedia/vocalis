import VocalisContracts

/// Internal request handed from ``SystemTTSService`` to a speech engine.
///
/// Mirrors the spoken fields of ``TTSUtterance`` without exposing AVFoundation
/// types to the service state machine or to tests.
struct SpeechRequest: Equatable, Sendable {
  /// Text to speak, exactly as supplied.
  var text: String

  /// Language of ``text``.
  var language: LanguageTag

  /// Requested voice, or `nil` for the system default of ``language``.
  var voice: TTSVoice?

  /// Speech rate from 0 to 1.
  var rate: Double

  /// Pitch multiplier from 0.5 to 2.0.
  var pitch: Double

  /// Creates a request from a validated utterance.
  init(utterance: TTSUtterance) {
    self.text = utterance.text
    self.language = utterance.language
    self.voice = utterance.voice
    self.rate = utterance.rate
    self.pitch = utterance.pitch
  }
}

/// Internal failure a speech engine reports before mapping to ``TTSError``.
enum SpeechEngineError: Error, Hashable, Sendable {
  /// The requested voice, or a system voice for the language, is not installed.
  case voiceUnavailable

  /// Audio output could not be prepared or activated.
  case audioUnavailable

  /// The system synthesizer could not start or complete playback.
  case synthesisFailed

  /// The content-free contract error for this engine failure.
  var ttsError: TTSError {
    switch self {
    case .voiceUnavailable:
      .voiceUnavailable
    case .audioUnavailable:
      .audioUnavailable
    case .synthesisFailed:
      .synthesisFailed
    }
  }
}

/// Lifecycle events a speech engine emits for an accepted utterance.
enum SpeechEngineEvent: Equatable, Sendable {
  /// Playback started.
  case started

  /// Playback completed normally.
  case finished

  /// Playback was cancelled unexpectedly; intentional stops are handled by
  /// the service before asking the engine to stop.
  case cancelled

  /// Playback failed with a typed engine failure.
  case failed(SpeechEngineError)
}

/// Seam between the TTS state machine and `AVSpeechSynthesizer`.
///
/// Tests inject a deterministic stub; production uses ``SystemSpeechEngine``.
/// No AVFoundation type crosses this protocol.
@MainActor
protocol SpeechSynthesizing: AnyObject {
  /// Accepts `request` and starts playback, reporting lifecycle events through
  /// `onEvent`. Throws before playback starts when the voice or audio output
  /// is unavailable.
  func speak(
    _ request: SpeechRequest,
    onEvent: @escaping @MainActor @Sendable (SpeechEngineEvent) -> Void
  ) throws(SpeechEngineError)

  /// Cancels any active playback immediately and ignores late callbacks.
  func stop()
}
