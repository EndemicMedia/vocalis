import Foundation

/// The state of "Learn my voice level".
public enum VoiceLevelSample: Sendable, Equatable {
  case idle
  case listening
  case failed
}

/// Rule 3 of who spoke (`18` section 6.5): the user sits close to the iPad, so
/// a line about as loud as their sample is "probably you". Only the sound level
/// is used: no voiceprint is made or kept.
enum OwnVoice {
  /// Frames below this are pauses.
  static let speechLevel = EnergyVAD().minimumLevel
  static let minimumFrames = 5
  /// A line may be a little quieter than the sample.
  static let margin = 0.8

  /// The upper quartile of the speech frames: steadier than the peak, and
  /// pauses do not pull it down.
  static func loudness(of levels: [Double]) -> Double? {
    let speech = levels.filter { $0 >= speechLevel }.sorted()
    guard speech.count >= minimumFrames else { return nil }
    return speech[speech.count * 3 / 4]
  }

  static func threshold(fromSample levels: [Double]) -> Double? {
    loudness(of: levels).map { $0 * margin }
  }

  static func isProbablyUser(levels: [Double], threshold: Double?) -> Bool {
    guard let threshold, let loudness = loudness(of: levels) else { return false }
    return loudness >= threshold
  }
}
