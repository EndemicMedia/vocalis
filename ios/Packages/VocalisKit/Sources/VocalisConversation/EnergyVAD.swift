import VocalisContracts

/// Speech or silence from audio energy, with an adaptive noise floor. Pure and
/// deterministic. Not a speech model: loud noise counts as speech, and the
/// "done" control and the thresholds are the user's way around that.
public struct EnergyVAD: Sendable {
  /// Lowest level ever counted as speech.
  public var minimumLevel: Double
  /// Speech starts this many times above the noise floor.
  public var onsetRatio: Double
  /// Speech goes on down to this many times the noise floor.
  public var releaseRatio: Double
  /// How fast a rising floor follows a non-speech frame, 0 to 1.
  public var adaptation: Double

  public private(set) var noiseFloor: Double
  private var isSpeech = false

  public init(
    minimumLevel: Double = 0.01,
    onsetRatio: Double = 3,
    releaseRatio: Double = 2,
    adaptation: Double = 0.05,
    noiseFloor: Double = 0.002
  ) {
    self.minimumLevel = minimumLevel
    self.onsetRatio = onsetRatio
    self.releaseRatio = releaseRatio
    self.adaptation = adaptation
    self.noiseFloor = noiseFloor
  }

  public mutating func process(_ frame: AudioFrame) -> VoiceActivity {
    let level = Self.level(of: frame.samples)
    let ratio = isSpeech ? releaseRatio : onsetRatio
    isSpeech = level >= max(minimumLevel, noiseFloor * ratio)
    if !isSpeech {
      noiseFloor = level < noiseFloor ? level : noiseFloor + (level - noiseFloor) * adaptation
    }
    return VoiceActivity(isSpeech: isSpeech, level: level)
  }

  static func level(of samples: [Float]) -> Double {
    guard !samples.isEmpty else { return 0 }
    let sum = samples.reduce(0.0) { total, sample in
      sample.isFinite ? total + Double(sample) * Double(sample) : total
    }
    return min((sum / Double(samples.count)).squareRoot(), 1)
  }
}
