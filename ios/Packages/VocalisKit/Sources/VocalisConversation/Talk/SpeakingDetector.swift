import Foundation
import VocalisContracts

/// Whether someone is speaking, from the sound level alone: no model, no words.
struct SpeakingDetector {
  /// The mark stays this long, so it does not flicker between words.
  static let hold: TimeInterval = 0.6

  private var activity = EnergyVAD()
  private var lastSpeech: Date?

  mutating func isSpeaking(level: Double, at time: Date) -> Bool {
    // A frame of one sample has that sample as its level.
    if activity.process(AudioFrame(samples: [Float(level)], time: 0)).isSpeech {
      lastSpeech = time
    }
    guard let lastSpeech else { return false }
    return time.timeIntervalSince(lastSpeech) < Self.hold
  }
}
