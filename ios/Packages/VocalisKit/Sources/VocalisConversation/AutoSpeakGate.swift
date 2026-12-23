import Foundation
import VocalisContracts

/// Decides whether anything is spoken without a tap (`17` sections 7.2 to 7.4
/// and owner decision 11). A pure table: there is no input that skips a check,
/// and suggestions have no way in.
public struct AutoSpeakGate: Hashable, Sendable {
  /// Lowest model confidence that counts as trusted. A proposal, not yet
  /// measured.
  public static let defaultConfidenceThreshold = 0.8

  public let confidenceThreshold: Double

  public init(confidenceThreshold: Double = AutoSpeakGate.defaultConfidenceThreshold) {
    self.confidenceThreshold = confidenceThreshold
  }

  /// - Parameter verdict: the judge's answer, or `nil` when it did not run.
  ///   `nil` counts as a failed judge.
  public func decide(
    _ turn: AutoSpeakTurn, verdict: FaithfulnessVerdict?, settings: ConversationSettings
  ) -> AutoSpeakDecision {
    // 1. Cases where Vocalis never speaks by itself, whatever the setting.
    var stops: Set<AutoSpeakBlock> = []
    if turn.mode == .choose { stops.insert(.chooseMode) }
    if settings.effectiveAnsweringStyle == .iSayIt { stops.insert(.userSaysIt) }
    if turn.mode != .choose, !settings.confirmedModes.contains(turn.mode) {
      stops.insert(.modeNotConfirmed)
    }
    if !turn.isIndicatorVisible { stops.insert(.indicatorNotVisible) }
    // Recognition doubt: the app does not know what the own words were.
    if !isTrusted(turn.recognition) || Self.isBlank(turn.heard) {
      stops.insert(.recognitionNotTrusted)
    }
    // A turn the app opened by listening must be shown to be the user's.
    if turn.speaker == .unverified || (turn.mode == .live && turn.speaker != .verifiedUser) {
      stops.insert(.speakerNotVerified)
    }
    if turn.isRepeatOfLastSpoken { stops.insert(.repeatOfLastSpoken) }
    if turn.isAppSpeechPlaying { stops.insert(.appSpeechPlaying) }
    if turn.isAssistiveTechnologyRunning { stops.insert(.assistiveTechnologyRunning) }
    if !stops.isEmpty { return .choose(reasons: stops, then: nil) }

    // 2. The two independent checks on the rewrite.
    var doubts: Set<AutoSpeakBlock> = []
    let hasRewrite = !Self.isBlank(turn.rewrite ?? "")
    if !hasRewrite { doubts.insert(.noRewrite) }
    if !turn.ruleIssues.isEmpty { doubts.insert(.rulesFailed) }
    switch verdict {
    case .faithful: break
    case .unfaithful: doubts.insert(.judgeDisagreed)
    case .unsure, nil: doubts.insert(.judgeFailed)
    }
    let delay = settings.delay(for: turn.mode)
    if doubts.isEmpty { return .speakRewrite(after: delay) }

    // 3. Not sure: the user's setting.
    switch settings.unsureBehaviour(for: turn.mode) {
    case .showChoices:
      return .choose(reasons: doubts, then: nil)
    case .speakOwnWords:
      return .speakOwnWords(after: delay, reasons: doubts)
    case .showChoicesThenSpeak(let seconds):
      let range = UnsureBehaviour.countdownRange
      let countdown =
        seconds.isFinite
        ? min(max(seconds, range.lowerBound), range.upperBound)
        : UnsureBehaviour.defaultCountdown
      let choice: SpokenChoice =
        hasRewrite && Self.isWordingOnly(ruleIssues: turn.ruleIssues, verdict: verdict)
        ? .rewrite : .ownWords
      return .choose(reasons: doubts, then: TimedSpeech(choice: choice, delay: countdown))
    }
  }

  /// Owner decision 11: the countdown may end in the rephrasing only when the
  /// doubt is about wording alone. A changed number, name, dose or medicine,
  /// negation or new item, or a judge that failed or timed out, means the own
  /// words. This reads "wording alone" narrowly: unit or time, dropped content,
  /// a changed speech act and an unexplained disagreement are also not wording.
  public static func isWordingOnly(
    ruleIssues: Set<RewriteRuleIssue>, verdict: FaithfulnessVerdict?
  ) -> Bool {
    guard ruleIssues.isSubset(of: [.wording]) else { return false }
    switch verdict {
    case .faithful: return true
    case .unfaithful(let issues): return issues == [.wording]
    case .unsure, nil: return false
    }
  }

  func isTrusted(_ recognition: RecognitionTrust) -> Bool {
    switch recognition {
    case .typed, .vocabularyMatch: true
    case .recognised(let confidence):
      // A heuristic is not a signal from the recognizer.
      confidence.map { $0.source == .model && $0.value >= confidenceThreshold } ?? false
    }
  }

  private static func isBlank(_ text: String) -> Bool {
    text.allSatisfy(\.isWhitespace)
  }
}
