import Foundation
import VocalisContracts

/// Capture that also delivers frames while it runs.
public protocol FrameStreamingCapture: AudioCaptureService {
  /// Starts capturing and returns the frames. Nothing is accumulated. The
  /// stream ends on ``AudioCaptureService/cancel()`` or when the system takes
  /// the microphone away (interruption, route change).
  ///
  /// - Throws: as ``AudioCaptureService/start()``.
  func startStreaming() async throws(AudioCaptureError) -> AsyncStream<AudioFrame>
}

/// Whether on-device recognition can run for a language.
public enum RecognizerAvailability: Hashable, Sendable {
  case available
  /// No on-device recognition for this language on this iPad. There is no
  /// network fallback.
  case unsupported
  /// Supported, but not usable right now.
  case temporarilyUnavailable
}

/// A recognizer that takes audio as it arrives. On device only.
public protocol StreamingSpeechRecognizer: Sendable {
  func availability(for language: LanguageTag) -> RecognizerAvailability

  func makeSession(language: LanguageTag) throws(STTError) -> any RecognitionSession
}

/// Recognition of one turn.
public protocol RecognitionSession: Sendable {
  /// The whole text heard so far, newest last. Ends with the session.
  var partials: AsyncStream<String> { get }

  /// Frames must be appended in order.
  func append(_ frame: AudioFrame)

  /// No more audio: waits for the final result.
  func finish() async throws(STTError) -> STTResult

  func cancel()
}
