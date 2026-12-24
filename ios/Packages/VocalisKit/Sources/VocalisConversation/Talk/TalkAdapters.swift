import Foundation
import VocalisContracts

/// Rephrasing through the app's ``ExpansionService``.
///
/// The service has no conversation rule check and, without a judge, no second
/// look, so nothing from here can ever be spoken without a tap.
public struct ExpansionTalkRephraser: TalkRephrasing {
  private let service: any ExpansionService
  private let faithfulness: (any FaithfulnessJudging)?
  private let style: @Sendable () async -> ExpansionStyle?

  /// - Parameter style: The user's own style, asked for on each request.
  public init(
    service: any ExpansionService,
    judge: (any FaithfulnessJudging)? = nil,
    style: @escaping @Sendable () async -> ExpansionStyle? = { nil }
  ) {
    self.service = service
    self.faithfulness = judge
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
        candidate: copy, ruleIssues: [.wording], isFromPartialResult: result.isPartial)
    }
  }
}
