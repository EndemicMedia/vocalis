import Foundation

/// When Vocalis speaks (`17` section 3). The names are kept in Settings and in
/// code; the screen says "When I tap", "After a short wait" and "As I talk".
public enum ConversationMode: String, Codable, Sendable, CaseIterable {
  case choose
  case quick
  case live
}

/// The answer to "How do you want to answer?" (`21`, question 1).
public enum AnsweringStyle: String, Codable, Sendable, CaseIterable {
  case vocalisSpeaks = "vocalis-speaks"
  case iSayIt = "i-say-it"
}

/// How Talk is laid out (`20` section 6.2.15). Layout only.
public enum TalkView: String, Codable, Sendable, CaseIterable {
  case full
  case focus
  case faceToFace
}

/// How much Talk shows about the conversation. ``standard`` is the yes to
/// reading it (`19` question 1); until a level is chosen nothing is read.
public enum ReadingLevel: String, Codable, Sendable, CaseIterable {
  case simple
  case standard
}

/// One thing ``ReadingLevel/standard`` shows, each with its own switch.
public enum ReadingOption: String, Codable, Sendable, CaseIterable {
  case tone
  case style
  case impression
}

/// How "Answer by voice" is held open.
public enum VoiceInputGesture: String, Codable, Sendable, CaseIterable {
  case tap
  case hold
}

/// What the first button of a wording does.
public enum PrimaryReplyAction: String, Sendable {
  case speak
  case showLarge
}

/// What Vocalis does when a check did not pass (`17` section 7.4). No value
/// turns a check off.
public enum UnsureBehaviour: Codable, Hashable, Sendable {
  case showChoices
  case speakOwnWords
  /// Countdown in seconds, limited to ``countdownRange`` where it is used.
  case showChoicesThenSpeak(after: TimeInterval)

  public static let countdownRange: ClosedRange<TimeInterval> = 2...15
  public static let defaultCountdown: TimeInterval = 5
}

/// The user's conversation choices. Decoding tolerates missing keys so that a
/// later field does not lose the earlier ones.
public struct ConversationSettings: Codable, Hashable, Sendable {
  public static let delayRange: ClosedRange<TimeInterval> = 0...5
  public static let defaultQuickDelay: TimeInterval = 3
  public static let defaultLiveDelay: TimeInterval = 0

  /// `nil` until the user has been asked.
  public var answeringStyle: AnsweringStyle?
  /// "I can't talk now". Temporary, and never changes ``answeringStyle``.
  public var cannotTalkNow: Bool
  public var mode: ConversationMode
  /// Automatic modes the user turned on after reading the explanation.
  public var confirmedModes: Set<ConversationMode>
  public var quickUnsure: UnsureBehaviour
  public var liveUnsure: UnsureBehaviour
  public var quickDelay: TimeInterval
  public var liveDelay: TimeInterval
  public var isHistoryEnabled: Bool
  public var talkView: TalkView
  /// `nil` until the user has chosen.
  public var readingLevel: ReadingLevel?
  /// Readings the user turned off while at ``ReadingLevel/standard``.
  public var hiddenReadings: Set<ReadingOption>
  public var voiceInputGesture: VoiceInputGesture
  public var playsSounds: Bool
  /// Sound level above which a heard line is "probably you"; `nil` until the
  /// user has let Vocalis learn it.
  public var ownVoiceLevel: Double?

  public init(
    answeringStyle: AnsweringStyle? = nil,
    cannotTalkNow: Bool = false,
    mode: ConversationMode = .choose,
    confirmedModes: Set<ConversationMode> = [],
    quickUnsure: UnsureBehaviour = .showChoices,
    liveUnsure: UnsureBehaviour = .showChoices,
    quickDelay: TimeInterval = ConversationSettings.defaultQuickDelay,
    liveDelay: TimeInterval = ConversationSettings.defaultLiveDelay,
    isHistoryEnabled: Bool = true,
    talkView: TalkView = .full,
    readingLevel: ReadingLevel? = nil,
    hiddenReadings: Set<ReadingOption> = [],
    voiceInputGesture: VoiceInputGesture = .tap,
    playsSounds: Bool = true,
    ownVoiceLevel: Double? = nil
  ) {
    self.answeringStyle = answeringStyle
    self.cannotTalkNow = cannotTalkNow
    self.mode = mode
    self.confirmedModes = confirmedModes
    self.quickUnsure = quickUnsure
    self.liveUnsure = liveUnsure
    self.quickDelay = quickDelay
    self.liveDelay = liveDelay
    self.isHistoryEnabled = isHistoryEnabled
    self.talkView = talkView
    self.readingLevel = readingLevel
    self.hiddenReadings = hiddenReadings
    self.voiceInputGesture = voiceInputGesture
    self.playsSounds = playsSounds
    self.ownVoiceLevel = ownVoiceLevel
  }

  public init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    let defaults = ConversationSettings()
    func read<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
      ((try? values.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
    answeringStyle = read(.answeringStyle, defaults.answeringStyle)
    cannotTalkNow = read(.cannotTalkNow, defaults.cannotTalkNow)
    mode = read(.mode, defaults.mode)
    confirmedModes = read(.confirmedModes, defaults.confirmedModes)
    quickUnsure = read(.quickUnsure, defaults.quickUnsure)
    liveUnsure = read(.liveUnsure, defaults.liveUnsure)
    quickDelay = read(.quickDelay, defaults.quickDelay)
    liveDelay = read(.liveDelay, defaults.liveDelay)
    isHistoryEnabled = read(.isHistoryEnabled, defaults.isHistoryEnabled)
    talkView = read(.talkView, defaults.talkView)
    readingLevel = read(.readingLevel, defaults.readingLevel)
    hiddenReadings = read(.hiddenReadings, defaults.hiddenReadings)
    voiceInputGesture = read(.voiceInputGesture, defaults.voiceInputGesture)
    playsSounds = read(.playsSounds, defaults.playsSounds)
    ownVoiceLevel = read(.ownVoiceLevel, defaults.ownVoiceLevel)
  }

  /// Whether the conversation may be read and its readings shown.
  public var showsReadings: Bool { readingLevel == .standard }

  public func shows(_ kind: ReadingOption) -> Bool {
    showsReadings && !hiddenReadings.contains(kind)
  }

  public var needsAnsweringStyleQuestion: Bool { answeringStyle == nil }

  /// The style in force now. Someone who cannot talk is spoken for.
  public var effectiveAnsweringStyle: AnsweringStyle {
    cannotTalkNow ? .vocalisSpeaks : (answeringStyle ?? .vocalisSpeaks)
  }

  public var primaryReplyAction: PrimaryReplyAction {
    effectiveAnsweringStyle == .iSayIt ? .showLarge : .speak
  }

  public func unsureBehaviour(for mode: ConversationMode) -> UnsureBehaviour {
    mode == .live ? liveUnsure : quickUnsure
  }

  /// Delay before automatic speech, limited to ``delayRange``.
  public func delay(for mode: ConversationMode) -> TimeInterval {
    let value = mode == .live ? liveDelay : quickDelay
    let fallback = mode == .live ? Self.defaultLiveDelay : Self.defaultQuickDelay
    guard value.isFinite else { return fallback }
    return min(max(value, Self.delayRange.lowerBound), Self.delayRange.upperBound)
  }
}
