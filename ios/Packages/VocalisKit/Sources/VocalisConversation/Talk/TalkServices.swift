import Foundation
import VocalisContracts

/// "Change how it sounds".
public enum TalkRewording: String, Sendable, CaseIterable {
  case softer, firmer, shorter, clearer
}

/// One wording written by the app, with what the rule checks found.
public struct TalkRewrite: Hashable, Sendable {
  public var candidate: Candidate
  public var ruleIssues: Set<RewriteRuleIssue>
  /// Some of the model's output for the same request could not be read.
  public var isFromPartialResult: Bool

  public init(
    candidate: Candidate, ruleIssues: Set<RewriteRuleIssue> = [], isFromPartialResult: Bool = false
  ) {
    self.candidate = candidate
    self.ruleIssues = ruleIssues
    self.isFromPartialResult = isFromPartialResult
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
