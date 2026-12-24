import Foundation
import VocalisContracts

/// No microphone or recognizer: typing, phrases and speech output still work.
public struct UnavailableSpeechInput: TalkSpeechInput {
  public init() {}

  public var isAvailable: Bool { false }
  public func events() async -> AsyncStream<TalkHeardEvent> { AsyncStream { $0.finish() } }
  public func setMicrophone(_ use: MicrophoneUse) async {}
  public func finishTurn() async throws(STTError) -> TalkTranscript { throw .noUsableModel }
  public func discardTurn() async {}
}

/// A question mark is the only signal; no readings are invented.
public struct PunctuationTalkInsight: TalkInsight {
  public init() {}

  public func isQuestion(_ line: String, language: LanguageTag) async -> Bool {
    line.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?")
  }

  public func readings(lines: [String], language: LanguageTag) async -> [TalkReading] { [] }
}

/// Rephrasing through the app's ``ExpansionService``.
///
/// The service has no conversation rule check and, without a judge, no second
/// look, so nothing from here can ever be spoken without a tap.
public struct ExpansionTalkRephraser: TalkRephrasing {
  private let service: any ExpansionService
  private let faithfulness: (any FaithfulnessJudging)?

  public init(service: any ExpansionService, judge: (any FaithfulnessJudging)? = nil) {
    self.service = service
    self.faithfulness = judge
  }

  public func rephrase(_ ownWords: String, language: LanguageTag) async throws(ExpansionError)
    -> [TalkRewrite]
  {
    try await expand(ExpansionRequest(fragment: ownWords, language: language))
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
      return TalkRewrite(candidate: copy, ruleIssues: [.wording])
    }
  }
}
