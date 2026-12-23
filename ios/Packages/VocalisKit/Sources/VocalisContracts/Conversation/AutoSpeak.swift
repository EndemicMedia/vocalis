import Foundation

/// What the deterministic rule checks found in a rewrite (`17` section 7.2,
/// check 3).
public enum RewriteRuleIssue: String, Hashable, Sendable, CaseIterable {
  case numberChanged
  case nameChanged
  case doseOrMedicineChanged
  case negationChanged
  case unitOrTimeChanged
  case addedContent
  case droppedContent
  case speechActChanged
  /// A function word or form of words outside the closed list. Facts match.
  case wording
}

/// How far the recognizer can be trusted for one turn (`17` section 7.2,
/// check 2).
public enum RecognitionTrust: Hashable, Sendable {
  /// The user typed the words.
  case typed
  /// The recognizer's own signal, or `nil` when it has none.
  case recognised(STTConfidence?)
  /// The turn matched a personal vocabulary recording.
  case vocabularyMatch
}

/// Whose voice the turn was (`17` section 7.2, check 5).
public enum SpeakerCheck: String, Hashable, Sendable {
  /// The user opened the turn by touch or switch.
  case openedByTouch
  case verifiedUser
  case unverified
}

/// Everything the gate looks at. There is no field that skips a check.
public struct AutoSpeakTurn: Hashable, Sendable {
  public var mode: ConversationMode
  public var heard: String
  /// The best rephrasing, or `nil` when there is none.
  public var rewrite: String?
  public var ruleIssues: Set<RewriteRuleIssue>
  public var recognition: RecognitionTrust
  public var speaker: SpeakerCheck
  public var isRepeatOfLastSpoken: Bool
  public var isAppSpeechPlaying: Bool
  public var isIndicatorVisible: Bool
  /// VoiceOver, Switch Control, AssistiveTouch or Voice Control is running.
  public var isAssistiveTechnologyRunning: Bool

  public init(
    mode: ConversationMode,
    heard: String,
    rewrite: String?,
    ruleIssues: Set<RewriteRuleIssue> = [],
    recognition: RecognitionTrust,
    speaker: SpeakerCheck,
    isRepeatOfLastSpoken: Bool = false,
    isAppSpeechPlaying: Bool = false,
    isIndicatorVisible: Bool = true,
    isAssistiveTechnologyRunning: Bool = false
  ) {
    self.mode = mode
    self.heard = heard
    self.rewrite = rewrite
    self.ruleIssues = ruleIssues
    self.recognition = recognition
    self.speaker = speaker
    self.isRepeatOfLastSpoken = isRepeatOfLastSpoken
    self.isAppSpeechPlaying = isAppSpeechPlaying
    self.isIndicatorVisible = isIndicatorVisible
    self.isAssistiveTechnologyRunning = isAssistiveTechnologyRunning
  }
}

/// Content-free reasons nothing, or not the rewrite, is spoken at once.
public enum AutoSpeakBlock: String, Hashable, Sendable, CaseIterable {
  case chooseMode
  case userSaysIt
  case modeNotConfirmed
  case indicatorNotVisible
  case recognitionNotTrusted
  case speakerNotVerified
  case repeatOfLastSpoken
  case appSpeechPlaying
  case assistiveTechnologyRunning
  case noRewrite
  case rulesFailed
  case judgeDisagreed
  case judgeFailed
}

public enum SpokenChoice: String, Hashable, Sendable {
  case ownWords
  case rewrite
}

public struct TimedSpeech: Hashable, Sendable {
  public var choice: SpokenChoice
  public var delay: TimeInterval

  public init(choice: SpokenChoice, delay: TimeInterval) {
    self.choice = choice
    self.delay = delay
  }
}

public enum AutoSpeakDecision: Hashable, Sendable {
  /// Only when the rules and the judge both passed.
  case speakRewrite(after: TimeInterval)
  /// The user's "not sure" setting.
  case speakOwnWords(after: TimeInterval, reasons: Set<AutoSpeakBlock>)
  /// Show the options and wait. `then` is the visible countdown, if any.
  case choose(reasons: Set<AutoSpeakBlock>, then: TimedSpeech?)
}
