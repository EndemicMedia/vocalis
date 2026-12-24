import Foundation

/// Speech or silence for successive frames. Stateful: feed frames in order.
/// `EnergyVAD` in `VocalisConversation` conforms.
public protocol FrameVoiceActivityDetecting: Sendable {
  mutating func process(_ frame: AudioFrame) -> VoiceActivity
}

/// Turns voice activity into turn events. `TurnDetector` in
/// `VocalisConversation` conforms.
public protocol TurnEndpointing: Sendable {
  mutating func ingest(
    _ activity: VoiceActivity, at time: TimeInterval, duration: TimeInterval
  ) -> [TurnEvent]
  /// The "done" control.
  mutating func closeNow(at time: TimeInterval) -> [TurnEvent]
  /// The "keep going" control.
  mutating func keepGoing()
  mutating func reset()
}
