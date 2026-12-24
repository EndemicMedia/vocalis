import Foundation

/// Whose turn it is.
public enum SpeechTurnKind: String, Hashable, Sendable {
  /// Heard while listening to the conversation.
  case heard
  /// The user opened it with "Answer by voice".
  case answer
}

public struct SpeechTurn: Hashable, Sendable {
  public var id: Int
  public var kind: SpeechTurnKind

  public init(id: Int, kind: SpeechTurnKind) {
    self.id = id
    self.kind = kind
  }
}

/// What speech input reports. Every turn that was reported as started ends with
/// `transcript` or `failed`, unless it is discarded.
public enum SpeechInputEvent: Hashable, Sendable {
  case microphone(isOn: Bool)
  /// Input level, 0 to 1.
  case level(Double)
  case started(SpeechTurn)
  case partial(SpeechTurn, String)
  case softEndpoint(SpeechTurn)
  case closed(SpeechTurn, TurnEndReason)
  case transcript(SpeechTurn, STTResult)
  case failed(SpeechTurn, STTError)
  /// The system took the microphone away. Listening does not restart itself.
  case interrupted
}

/// Whether speech input can start (`20`, states `talk-permission-ask`,
/// `talk-permission-denied` and `talk-recognizer-missing`).
public enum SpeechReadiness: Hashable, Sendable {
  case ready
  /// Explain, then call ``SpeechInput/requestAccess(for:)``.
  case needsPermission
  case microphoneDenied
  case recognitionDenied
  case languageUnsupported(LanguageTag)
  case recognizerUnavailable
}

public enum SpeechInputError: Error, Hashable, Sendable {
  case notReady(SpeechReadiness)
  case capture(AudioCaptureError)
}

/// Microphone, turn detection and on-device recognition together: what the Talk
/// screen listens through.
public protocol SpeechInput: AppService {
  /// Consume from one place only.
  var events: AsyncStream<SpeechInputEvent> { get }

  /// Never prompts.
  func readiness(for language: LanguageTag) async -> SpeechReadiness

  /// The only call that may show a permission prompt.
  func requestAccess(for language: LanguageTag) async -> SpeechReadiness

  /// Listens to the conversation until ``pauseListening()`` or ``stop()``.
  func startListening(language: LanguageTag, profile: EndpointingProfile)
    async throws(SpeechInputError)

  /// Turns the microphone off and drops the open turn. Results of turns that
  /// already closed still arrive.
  func pauseListening() async

  /// "Answer by voice": records from now until ``done()`` or silence.
  func startAnswer(language: LanguageTag, profile: EndpointingProfile)
    async throws(SpeechInputError)

  /// The "done" control.
  func done() async

  /// The "keep going" control.
  func keepGoing() async

  /// Drops the open turn and any result not yet delivered.
  func discard() async

  /// Turns the microphone off and drops everything not yet delivered.
  func stop() async

  /// Half-duplex: `true` before Vocalis speaks and `false` after.
  func setHeld(_ held: Bool) async throws(SpeechInputError)
}
