import Foundation

/// A short block of 16 kHz mono audio. Transient: not `Codable`.
public struct AudioFrame: Hashable, Sendable {
  public var samples: [Float]
  /// Start of the frame, in seconds from the start of listening.
  public var time: TimeInterval

  public init(samples: [Float], time: TimeInterval) {
    self.samples = samples
    self.time = time
  }

  public var duration: TimeInterval {
    TimeInterval(samples.count) / TimeInterval(PCMAudio.sampleRate)
  }
}

/// Voice activity for one frame.
public struct VoiceActivity: Hashable, Sendable {
  public var isSpeech: Bool
  /// Root mean square level of the frame, 0 to 1.
  public var level: Double

  public init(isSpeech: Bool, level: Double) {
    self.isSpeech = isSpeech
    self.level = level
  }
}

/// How long a silence ends a turn (`17` section 4.4).
public struct EndpointingProfile: Codable, Hashable, Sendable {
  public static let hardSilenceRange: ClosedRange<TimeInterval> = 0.5...6

  /// Silence after which work may start speculatively.
  public var softSilence: TimeInterval
  /// Silence that closes the turn, or `nil` for the "done" control only.
  public var hardSilence: TimeInterval?
  public var minimumSpeech: TimeInterval
  public var maximumTurn: TimeInterval
  public var preRoll: TimeInterval

  public init(
    softSilence: TimeInterval = 0.5,
    hardSilence: TimeInterval? = 1.2,
    minimumSpeech: TimeInterval = VADLimits.minimumSpeechDuration,
    maximumTurn: TimeInterval = 15,
    preRoll: TimeInterval = 0.3
  ) {
    let hard = hardSilence.map {
      min(max($0, Self.hardSilenceRange.lowerBound), Self.hardSilenceRange.upperBound)
    }
    self.softSilence = min(softSilence, hard ?? softSilence)
    self.hardSilence = hard
    self.minimumSpeech = minimumSpeech
    self.maximumTurn = maximumTurn
    self.preRoll = preRoll
  }

  public static let short = EndpointingProfile(hardSilence: 0.7)
  public static let standard = EndpointingProfile()
  public static let patient = EndpointingProfile(hardSilence: 2.5)
  public static let manual = EndpointingProfile(hardSilence: nil)
}

public enum TurnEndReason: String, Hashable, Sendable {
  case silence
  case userDone
  case maximumDuration
}

public enum TurnEvent: Hashable, Sendable {
  /// `at` includes the pre-roll.
  case speechStarted(at: TimeInterval)
  case softEndpoint
  case speechResumed
  /// `at` is where the turn's audio is cut.
  case hardEndpoint(reason: TurnEndReason, at: TimeInterval)
}
