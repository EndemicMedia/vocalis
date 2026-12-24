import Foundation
import VocalisContracts

/// A rephraser with fixed wordings.
public struct FixedTalkRephraser: TalkRephrasing {
  private let rewrites: [TalkRewrite]
  private let failure: ExpansionError?
  private let verdict: FaithfulnessVerdict

  public init(
    rewrites: [String] = [],
    failure: ExpansionError? = nil,
    verdict: FaithfulnessVerdict = .faithful
  ) {
    self.rewrites = rewrites.map { TalkRewrite(candidate: Candidate(text: $0)) }
    self.failure = failure
    self.verdict = verdict
  }

  public func rephrase(_ ownWords: String, language: LanguageTag) async throws(ExpansionError)
    -> [TalkRewrite]
  {
    if let failure { throw failure }
    return rewrites
  }

  public func reword(_ text: String, as kind: TalkRewording, language: LanguageTag)
    async throws(ExpansionError) -> [TalkRewrite]
  {
    if let failure { throw failure }
    return [TalkRewrite(candidate: Candidate(text: "\(kind.rawValue): \(text)"))]
  }

  public func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict { verdict }

  public func cancel() async {}
}
