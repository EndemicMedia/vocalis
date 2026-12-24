import Foundation
import VocalisContracts

/// What the listening side reports to the Talk screen.
public enum TalkHeardEvent: Hashable, Sendable {
  /// A finished sentence of another person. Held in memory only.
  case partnerLine(String)
  /// Live only: the user started to speak.
  case userSpeechStarted(SpeakerCheck)
  /// Silence ended the turn that is being captured.
  case turnEnded
  /// Sound level from 0 to 1.
  case level(Double)
}

/// The recognised words of one turn of the user.
public struct TalkTranscript: Hashable, Sendable {
  public var text: String
  public var recognition: RecognitionTrust

  public init(text: String, recognition: RecognitionTrust = .recognised(nil)) {
    self.text = text
    self.recognition = recognition
  }
}

/// Speech input of the Talk screen: microphone, turn detection and recognizer.
public protocol TalkSpeechInput: Sendable {
  /// `false` when nothing can hear: the screen then offers no voice control.
  var isAvailable: Bool { get }
  /// Called once by the store. The stream lives as long as the input.
  func events() async -> AsyncStream<TalkHeardEvent>
  /// The store calls this each time the session's need changes. `.off` and
  /// `.heldForSpeech` must drop audio.
  func setMicrophone(_ use: MicrophoneUse) async
  /// Recognises the turn captured since it opened.
  func finishTurn() async throws(STTError) -> TalkTranscript
  /// Drops the captured turn; a running ``finishTurn()`` may throw.
  func discardTurn() async
}

/// "Change how it sounds".
public enum TalkRewording: String, Sendable, CaseIterable {
  case softer, firmer, shorter, clearer
}

/// One wording written by the app, with what the rule checks found.
public struct TalkRewrite: Hashable, Sendable {
  public var candidate: Candidate
  public var ruleIssues: Set<RewriteRuleIssue>

  public init(candidate: Candidate, ruleIssues: Set<RewriteRuleIssue> = []) {
    self.candidate = candidate
    self.ruleIssues = ruleIssues
  }
}

public protocol TalkRephrasing: Sendable {
  /// Best first. The user's own words are never part of the result.
  func rephrase(_ ownWords: String, language: LanguageTag) async throws(ExpansionError)
    -> [TalkRewrite]
  /// A softer, firmer, shorter or clearer version of `text`.
  func reword(_ text: String, as kind: TalkRewording, language: LanguageTag)
    async throws(ExpansionError) -> [TalkRewrite]
  /// The second look at a rewrite, for the automatic modes.
  func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict
  func cancel() async
}

/// A reading of the whole conversation.
public struct TalkReading: Hashable, Sendable {
  public enum Kind: String, Sendable, CaseIterable { case tone, style }
  public enum Value: String, Sendable, CaseIterable {
    case positive, negative, neutral, mixed, unclear
    case formal, casual, playful
  }

  public var kind: Kind
  public var value: Value
  public var isProbable: Bool
  /// The line that led to the reading, for "Why?". In memory only.
  public var reason: String?

  public init(kind: Kind, value: Value, isProbable: Bool = false, reason: String? = nil) {
    self.kind = kind
    self.value = value
    self.isProbable = isProbable
    self.reason = reason
  }
}

/// What the app understands about the other people's words.
public protocol TalkInsight: Sendable {
  func isQuestion(_ line: String, language: LanguageTag) async -> Bool
  /// Empty while there are not enough words.
  func readings(lines: [String], language: LanguageTag) async -> [TalkReading]
}
