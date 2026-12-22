import Foundation

/// Silence trimming and deterministic segmentation (FR-014, FR-028; V6-T01
/// provisional, see ``AudioCaptureService``).
///
/// Conformers work off the main thread.
/// - The same audio and limit always give the same segments, in time order.
/// - No segment is longer than `maximumDuration`.
/// - Speech shorter than ``VADLimits/minimumSpeechDuration`` is dropped;
///   silence only gives an empty array.
/// - ``cancel()`` (or cancelling the calling task) releases pending audio and
///   ends the in-flight call with ``VADError/cancelled``. Calling it while idle
///   is allowed.
public protocol VADService: AppService {
  /// Splits `audio` into speech segments.
  ///
  /// - Parameter maximumDuration: the selected model's window in seconds.
  /// - Throws: ``VADError/invalidMaximumDuration`` when it is not finite or is
  ///   below the minimum speech duration, or ``VADError/cancelled``.
  func segment(_ audio: PCMAudio, maximumDuration: TimeInterval) async throws(VADError)
    -> [SpeechSegment]

  func cancel() async
}

/// Limits every ``VADService`` applies.
public enum VADLimits {
  /// Shortest speech kept, in seconds.
  public static let minimumSpeechDuration: TimeInterval = 0.3
}

/// One stretch of speech cut from a capture.
public struct SpeechSegment: Hashable, Sendable {
  public var audio: PCMAudio

  /// Offset from the start of the capture, in seconds.
  public var startTime: TimeInterval

  public init(audio: PCMAudio, startTime: TimeInterval) {
    self.audio = audio
    self.startTime = startTime
  }
}

/// Content-free segmentation failures.
public enum VADError: Error, Hashable, Sendable {
  case invalidMaximumDuration
  case cancelled
}
