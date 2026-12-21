import Foundation

/// Speaks locally authored text with the system speech synthesizer and
/// reports speaking state (FR-056, FR-058; frozen in V3-T01).
///
/// UI and view models depend only on this protocol and the value types in this
/// file, never on `AVSpeechSynthesizer`, `AVFoundation`/`AVFAudio`, SwiftData
/// or concrete adapter types (NFR-043, NFR-044). The adapter in `VocalisTTS`
/// is the only place that touches system speech APIs. Fakes in
/// `VocalisTestSupport` satisfy the same protocol for deterministic tests.
///
/// Conformers are actors or main-actor classes. Every operation is async, so
/// either isolation satisfies the protocol:
/// - ``speak(_:)`` validates first, cancels any speech already playing,
///   records the utterance as the replay target, switches state to
///   ``TTSSpeakingState/speaking`` and starts local playback. It returns when
///   playback finishes, is stopped, is superseded by a newer `speak` or
///   `replay` call, or the calling task is cancelled. Intentional stops,
///   supersession and task cancellation return normally, never as an error,
///   and stale callbacks from a superseded utterance never change state
///   (NFR-013).
/// - ``stop()`` cancels active playback and returns to
///   ``TTSSpeakingState/idle`` immediately (within one run-loop turn). It
///   keeps the last utterance so ``replay()`` still works. Stopping while
///   idle or failed is allowed and clears any failure state.
/// - ``replay()`` speaks the last validated utterance again with the same
///   text, language, voice, rate and pitch. It throws
///   ``TTSError/nothingToReplay`` before any utterance has been accepted.
/// - Errors are typed ``TTSError`` values that never carry utterance text
///   (NFR-023). A failed utterance leaves state at
///   ``TTSSpeakingState/failed(_:)`` until the next operation; the failed
///   utterance stays the replay target so the user can retry it.
///
/// Speaking state is observable through ``speakingState``. A UI flow that
/// awaits ``speak(_:)`` shows its speaking state for the duration of the call
/// and its fallback on a thrown ``TTSError``; an observable implementation may
/// additionally publish ``speakingState`` changes to SwiftUI.
///
/// `voice == nil` lets the adapter use the locally installed system voice for
/// the utterance language; the adapter throws ``TTSError/voiceUnavailable``
/// when no usable offline voice exists. Callers that need an explicit fallback
/// resolve a voice through ``TTSVoiceCatalog`` first and pass it in
/// ``TTSUtterance/voice``.
public protocol TTSService: AppService {
  /// Current playback state. See ``TTSSpeakingState``.
  var speakingState: TTSSpeakingState { get async }

  /// Speaks `utterance`, replacing any speech in progress.
  ///
  /// Validation runs before any state or playback changes, so an invalid
  /// utterance throws and leaves the current speech, last utterance and state
  /// untouched. A valid utterance becomes the replay target even when
  /// synthesis fails, so ``replay()`` can retry it.
  ///
  /// - Throws: validation errors from ``TTSUtterance/validate()``, then any
  ///   synthesis failure (``TTSError/voiceUnavailable``,
  ///   ``TTSError/audioUnavailable``, ``TTSError/synthesisFailed``).
  func speak(_ utterance: TTSUtterance) async throws(TTSError)

  /// Stops playback and returns to ``TTSSpeakingState/idle``.
  ///
  /// Keeps the last utterance for ``replay()``. Any suspended ``speak(_:)``
  /// or ``replay()`` call returns normally. Does not throw.
  func stop() async

  /// Speaks the last validated utterance again.
  ///
  /// - Throws: ``TTSError/nothingToReplay`` when no utterance was accepted, or
  ///   the same synthesis failures as ``speak(_:)``. The replay target is
  ///   unchanged, also on failure.
  func replay() async throws(TTSError)
}

/// One spoken-output request: text plus voice, rate and pitch.
///
/// Text is stored exactly as supplied (FR-099); ``validate()`` only rejects
/// invalid values and never trims or rewrites. Range constants mirror system
/// speech synthesis ranges without importing AVFAudio.
public struct TTSUtterance: Hashable, Sendable {
  /// Normal speech rate, 0 (slowest) to 1 (fastest).
  public static let normalRate = 0.5

  /// Lowest accepted speech rate.
  public static let minimumRate = 0.0

  /// Highest accepted speech rate.
  public static let maximumRate = 1.0

  /// Normal pitch multiplier.
  public static let normalPitch = 1.0

  /// Lowest accepted pitch multiplier.
  public static let minimumPitch = 0.5

  /// Highest accepted pitch multiplier.
  public static let maximumPitch = 2.0

  /// Text to speak, exactly as authored or selected.
  public var text: String

  /// Language of ``text``. Used to pick the default voice when ``voice`` is
  /// `nil`.
  public var language: LanguageTag

  /// Voice to use, or `nil` for the system default voice for ``language``.
  public var voice: TTSVoice?

  /// Speech rate from ``minimumRate`` to ``maximumRate``; ``normalRate`` is
  /// the default.
  public var rate: Double

  /// Pitch multiplier from ``minimumPitch`` to ``maximumPitch``;
  /// ``normalPitch`` is the default.
  public var pitch: Double

  /// Creates a request.
  public init(
    text: String,
    language: LanguageTag,
    voice: TTSVoice? = nil,
    rate: Double = TTSUtterance.normalRate,
    pitch: Double = TTSUtterance.normalPitch
  ) {
    self.text = text
    self.language = language
    self.voice = voice
    self.rate = rate
    self.pitch = pitch
  }

  /// Checks text, rate and pitch without trimming ``text``.
  ///
  /// - Throws: ``TTSError/emptyText`` when ``text`` is empty or only
  ///   whitespace; ``TTSError/textTooLong(limit:)`` above
  ///   ``ContentLimits/maximumTextLength``; ``TTSError/invalidRate`` or
  ///   ``TTSError/invalidPitch`` outside the ranges above.
  public func validate() throws(TTSError) {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw .emptyText
    }
    guard text.count <= ContentLimits.maximumTextLength else {
      throw .textTooLong(limit: ContentLimits.maximumTextLength)
    }
    guard rate.isFinite, (Self.minimumRate...Self.maximumRate).contains(rate) else {
      throw .invalidRate
    }
    guard pitch.isFinite, (Self.minimumPitch...Self.maximumPitch).contains(pitch) else {
      throw .invalidPitch
    }
  }
}

/// What a ``TTSService`` is doing right now.
public enum TTSSpeakingState: Hashable, Sendable {
  /// Nothing is playing; stop and replay controls are idle.
  case idle

  /// Playback of an utterance is in progress.
  case speaking

  /// Playback failed with a typed, content-free error. Cleared by `stop`, or
  /// replaced by the next `speak` or `replay` call.
  case failed(TTSError)

  /// `true` while state is ``speaking``.
  public var isSpeaking: Bool {
    if case .speaking = self {
      return true
    }
    return false
  }

  /// `true` while state is ``idle``.
  public var isIdle: Bool {
    self == .idle
  }

  /// The failure when state is ``failed(_:)``, otherwise `nil`.
  public var failure: TTSError? {
    if case .failed(let error) = self {
      return error
    }
    return nil
  }
}

/// Every failure a ``TTSService`` reports (FR-056, NFR-013).
///
/// Cases carry no utterance text, so an error or its ``code`` can be logged or
/// shown as a fallback category without leaking content (NFR-023). Concrete
/// adapter failures (`AVSpeechSynthesizer`, audio session) map to these cases
/// inside `VocalisTTS` and never cross the contract.
public enum TTSError: Error, Hashable, Sendable {
  /// Text is empty or only whitespace and newlines. Nothing changed.
  case emptyText

  /// Text is longer than `limit` characters (grapheme clusters). Nothing
  /// changed.
  case textTooLong(limit: Int)

  /// Speech rate is outside 0...1. Nothing changed.
  case invalidRate

  /// Pitch multiplier is outside 0.5...2.0. Nothing changed.
  case invalidPitch

  /// `replay()` was called before any utterance was accepted.
  case nothingToReplay

  /// The requested voice, or any usable system voice for the language, is not
  /// installed offline.
  case voiceUnavailable

  /// The system synthesizer could not start or complete playback.
  case synthesisFailed

  /// Audio output is unavailable (for example the audio session could not be
  /// activated).
  case audioUnavailable

  /// Stable content-free diagnostics code for logs and test assertions.
  public var code: String {
    switch self {
    case .emptyText:
      "empty-text"
    case .textTooLong:
      "text-too-long"
    case .invalidRate:
      "invalid-rate"
    case .invalidPitch:
      "invalid-pitch"
    case .nothingToReplay:
      "nothing-to-replay"
    case .voiceUnavailable:
      "voice-unavailable"
    case .synthesisFailed:
      "synthesis-failed"
    case .audioUnavailable:
      "audio-unavailable"
    }
  }
}
