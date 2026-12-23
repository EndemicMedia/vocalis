import Foundation
import VocalisContracts

/// Turns voice activity into turn events (`17` sections 4.3 and 4.4).
public struct TurnDetector: Sendable {
  public let profile: EndpointingProfile

  private enum Phase: Sendable {
    case waiting
    /// Sound that may become a turn; not yet long enough.
    case candidate
    case speaking
    case trailing
  }

  private var phase = Phase.waiting
  private var startTime: TimeInterval = 0
  private var spoken: TimeInterval = 0
  private var silence: TimeInterval = 0
  private var isHeldOpen = false
  /// End time and level of the frames of the last second, to cut a long turn.
  private var recent: [(end: TimeInterval, level: Double)] = []
  private static let tolerance = 1e-6

  public init(profile: EndpointingProfile = .standard) {
    self.profile = profile
  }

  /// `true` once ``TurnEvent/speechStarted(at:)`` was reported and until the
  /// turn closes.
  public var isTurnOpen: Bool { phase == .speaking || phase == .trailing }

  /// The "keep going" control: silence does not close this turn. The "done"
  /// control and the maximum length still do.
  public mutating func keepGoing() {
    if isTurnOpen { isHeldOpen = true }
  }

  public mutating func ingest(
    _ activity: VoiceActivity, at time: TimeInterval, duration: TimeInterval
  ) -> [TurnEvent] {
    let end = time + duration
    var events: [TurnEvent] = []

    if activity.isSpeech {
      silence = 0
      switch phase {
      case .waiting:
        phase = .candidate
        startTime = max(0, time - profile.preRoll)
        spoken = duration
        recent = []
      case .candidate, .speaking:
        spoken += duration
      case .trailing:
        spoken += duration
        phase = .speaking
        events.append(.speechResumed)
      }
      if phase == .candidate, spoken + Self.tolerance >= profile.minimumSpeech {
        phase = .speaking
        events.append(.speechStarted(at: startTime))
      }
    } else {
      silence += duration
      switch phase {
      case .waiting:
        break
      case .candidate:
        // A click or a breath: too short, and followed by a real pause.
        if silence + Self.tolerance >= profile.softSilence { reset() }
      case .speaking:
        if silence + Self.tolerance >= profile.softSilence {
          phase = .trailing
          events.append(.softEndpoint)
        }
      case .trailing:
        break
      }
      if phase == .trailing, !isHeldOpen, let hard = profile.hardSilence,
        silence + Self.tolerance >= hard
      {
        events.append(.hardEndpoint(reason: .silence, at: end))
        reset()
        return events
      }
    }

    guard phase != .waiting else { return events }
    recent.append((end, activity.level))
    recent.removeAll { $0.end < end - 1 }
    if isTurnOpen, end - startTime + Self.tolerance >= profile.maximumTurn {
      let cut = recent.min { $0.level < $1.level }?.end ?? end
      events.append(.hardEndpoint(reason: .maximumDuration, at: cut))
      reset()
    }
    return events
  }

  /// The user's "done" control. Closes any sound heard so far, however short:
  /// the user said it was a turn.
  public mutating func closeNow(at time: TimeInterval) -> [TurnEvent] {
    guard phase != .waiting else { return [] }
    var events: [TurnEvent] = []
    if phase == .candidate { events.append(.speechStarted(at: startTime)) }
    events.append(.hardEndpoint(reason: .userDone, at: time))
    reset()
    return events
  }

  public mutating func reset() {
    phase = .waiting
    spoken = 0
    silence = 0
    isHeldOpen = false
    recent = []
  }
}
