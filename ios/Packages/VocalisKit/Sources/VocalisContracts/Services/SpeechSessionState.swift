/// Speech input part of a communication turn (architecture section 4.2; V6-T01
/// provisional, see ``AudioCaptureService``).
///
/// No shared session state contract exists yet, so only the speech states live
/// here. ``idle`` hands over to the expansion flow with the reviewed
/// transcript.
public enum SpeechSessionState: Hashable, Sendable {
  /// Not listening; also the state after a cancellation.
  case idle
  case capturing
  case transcribing
  /// A transcript is waiting for review or editing.
  case transcriptReady(STTResult)
  /// Permission is denied: show guidance and the text and phrase fallback.
  case permissionDenied
  case captureFailed(AudioCaptureError)
  case transcriptionFailed(STTError)
}
