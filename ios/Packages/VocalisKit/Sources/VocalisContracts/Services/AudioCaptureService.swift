import Foundation

/// Push-to-talk microphone capture (FR-013, FR-021; V6-T01 provisional).
///
/// V6-T01 is not frozen yet: it depends on V5-T13. UI depends only on this
/// protocol and these value types, never on AVFoundation (NFR-043, NFR-044).
/// Change these types only through the V6-T01 owner (A0).
///
/// Conformers are actors or other `Sendable` types and capture off the main
/// thread.
/// - Permission is requested only by ``requestPermission()``, which callers
///   invoke on first speech use, never at launch (FR-020).
/// - ``stop()`` ends capture and hands the audio to the caller; the service
///   keeps no copy.
/// - ``cancel()`` stops the engine and releases all buffers and tasks before
///   returning. Calling it while idle is allowed. Audio never leaves the
///   process (FR-021).
public protocol AudioCaptureService: AppService {
  /// Current microphone permission. Reading it never prompts.
  var permission: MicrophonePermission { get async }

  /// `true` between a successful ``start()`` and ``stop()`` or ``cancel()``.
  var isCapturing: Bool { get async }

  /// Input level from 0 to 1 while capturing, otherwise `nil`.
  var inputLevel: Double? { get async }

  /// Prompts when undetermined and returns the resulting permission.
  func requestPermission() async -> MicrophonePermission

  /// Starts capturing.
  ///
  /// - Throws: ``AudioCaptureError/permissionDenied`` unless permission is
  ///   granted, ``AudioCaptureError/alreadyCapturing``, or
  ///   ``AudioCaptureError/unavailable``.
  func start() async throws(AudioCaptureError)

  /// Ends capture and returns 16 kHz mono audio.
  ///
  /// - Throws: ``AudioCaptureError/notCapturing``, including after
  ///   ``cancel()``, or ``AudioCaptureError/interrupted``.
  func stop() async throws(AudioCaptureError) -> PCMAudio

  /// Discards the capture.
  func cancel() async
}

/// Microphone permission as the app sees it.
public enum MicrophonePermission: String, Hashable, Sendable, CaseIterable {
  case undetermined
  case granted
  case denied
}

/// Mono PCM audio in the format STT adapters consume.
///
/// Deliberately not `Codable`: audio is transient and must not be persisted by
/// accident (NFR-023).
public struct PCMAudio: Hashable, Sendable {
  /// Required sample rate in hertz.
  public static let sampleRate = 16_000

  /// Samples from -1 to 1 at ``sampleRate``, one channel.
  public var samples: [Float]

  public init(samples: [Float]) {
    self.samples = samples
  }

  /// Length in seconds.
  public var duration: TimeInterval {
    TimeInterval(samples.count) / TimeInterval(Self.sampleRate)
  }
}

/// Content-free capture failures.
public enum AudioCaptureError: Error, Hashable, Sendable {
  case permissionDenied
  case unavailable
  case alreadyCapturing
  case notCapturing
  case interrupted
}
