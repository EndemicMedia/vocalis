import Foundation
import VocalisContracts

/// Rephrasing through the app's ``ExpansionService``.
///
/// Each wording is checked against the user's words by the rules, and by the
/// judge when asked. Without a guardrail policy the rules never pass, and
/// without a judge neither does the second look, so nothing from here can be
/// spoken without a tap.
public struct ExpansionTalkRephraser: TalkRephrasing {
  private let service: any ExpansionService
  private let faithfulness: (any FaithfulnessJudging)?
  private let rules: RewriteRuleChecker
  private let style: @Sendable () async -> ExpansionStyle?

  /// - Parameter style: The user's own style, asked for on each request.
  public init(
    service: any ExpansionService,
    judge: (any FaithfulnessJudging)? = nil,
    guardrails: (any GuardrailPolicy)? = nil,
    style: @escaping @Sendable () async -> ExpansionStyle? = { nil }
  ) {
    self.service = service
    self.faithfulness = judge
    self.rules = RewriteRuleChecker(policy: guardrails)
    self.style = style
  }

  public func rephrase(_ ownWords: String, language: LanguageTag) async throws(ExpansionError)
    -> [TalkRewrite]
  {
    try await expand(
      ExpansionRequest(fragment: ownWords, language: language, style: await style()))
  }

  public func reword(_ text: String, as kind: TalkRewording, language: LanguageTag)
    async throws(ExpansionError) -> [TalkRewrite]
  {
    let style = ExpansionStyle(
      name: kind.rawValue,
      summary: "Make it \(kind.rawValue). Add no apology, reason or promise.")
    return try await expand(
      ExpansionRequest(fragment: text, language: language, style: style, maxCandidates: 1))
  }

  public func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict {
    await faithfulness?.judge(request) ?? .unsure(.unavailable)
  }

  public func cancel() async {
    await service.cancel()
  }

  private func expand(_ request: ExpansionRequest) async throws(ExpansionError) -> [TalkRewrite] {
    let result = try await service.expand(request)
    return result.candidates.map { candidate in
      var copy = candidate
      if copy.modelMetadata == nil { copy.modelMetadata = result.modelMetadata }
      return TalkRewrite(
        candidate: copy, ruleIssues: rules.issues(in: copy, heard: request.fragment),
        isFromPartialResult: result.isPartial)
    }
  }
}
