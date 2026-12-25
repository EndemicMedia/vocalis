#if DEBUG
  import Foundation
  import VocalisContracts

  /// Generated PCM clips. No microphone or bundled file is used.
  public enum SpeechAudioFixtures {
    public static let short = tone(seconds: 2)
    public static let long = tone(seconds: 40)
    public static let silence = PCMAudio(samples: [Float](repeating: 0, count: PCMAudio.sampleRate))
    public static let blip = tone(seconds: 0.2)

    /// A deterministic square wave.
    public static func tone(seconds: Double) -> PCMAudio {
      let count = Int(seconds * Double(PCMAudio.sampleRate))
      return PCMAudio(samples: (0..<count).map { ($0 / 40).isMultiple(of: 2) ? 0.5 : -0.5 })
    }
  }

  /// Replays `audio` for every capture.
  public actor FakeAudioCaptureService: AudioCaptureService {
    public nonisolated var origin: ServiceOrigin { .fake }
    public private(set) var permission: MicrophonePermission
    public private(set) var isCapturing = false
    public private(set) var permissionRequestCount = 0
    private let grantsPermission: Bool
    private let audio: PCMAudio

    public init(
      audio: PCMAudio = SpeechAudioFixtures.short,
      permission: MicrophonePermission = .undetermined,
      grantsPermission: Bool = true
    ) {
      self.audio = audio
      self.permission = permission
      self.grantsPermission = grantsPermission
    }

    public var inputLevel: Double? { isCapturing ? 0.5 : nil }

    public func requestPermission() async -> MicrophonePermission {
      permissionRequestCount += 1
      if permission == .undetermined {
        permission = grantsPermission ? .granted : .denied
      }
      return permission
    }

    public func start() async throws(AudioCaptureError) {
      guard permission == .granted else { throw .permissionDenied }
      guard !isCapturing else { throw .alreadyCapturing }
      isCapturing = true
    }

    public func stop() async throws(AudioCaptureError) -> PCMAudio {
      guard isCapturing else { throw .notCapturing }
      isCapturing = false
      return audio
    }

    public func cancel() async {
      isCapturing = false
    }
  }
#endif
