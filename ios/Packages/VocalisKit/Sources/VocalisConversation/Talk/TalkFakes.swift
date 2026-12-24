import Foundation
import VocalisContracts

/// Speech input for previews and tests: events and transcripts are pushed by
/// the caller.
public actor ScriptedSpeechInput: TalkSpeechInput {
  public nonisolated let isAvailable: Bool
  public private(set) var microphone: [MicrophoneUse] = []
  public private(set) var discarded = 0
  private var transcripts: [TalkTranscript]
  private let stream: AsyncStream<TalkHeardEvent>
  private let continuation: AsyncStream<TalkHeardEvent>.Continuation

  public init(transcripts: [TalkTranscript] = [], isAvailable: Bool = true) {
    self.isAvailable = isAvailable
    self.transcripts = transcripts
    (stream, continuation) = AsyncStream<TalkHeardEvent>.makeStream()
  }

  public nonisolated func send(_ event: TalkHeardEvent) {
    continuation.yield(event)
  }

  public func events() async -> AsyncStream<TalkHeardEvent> { stream }

  public func setMicrophone(_ use: MicrophoneUse) async { microphone.append(use) }

  public func finishTurn() async throws(STTError) -> TalkTranscript {
    guard !transcripts.isEmpty else { throw .noSpeech }
    return transcripts.removeFirst()
  }

  public func discardTurn() async { discarded += 1 }
}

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

/// Fixed readings for previews and tests.
public struct FixedTalkInsight: TalkInsight {
  private let fixed: [TalkReading]

  public init(readings: [TalkReading] = []) {
    fixed = readings
  }

  public func isQuestion(_ line: String, language: LanguageTag) async -> Bool {
    line.hasSuffix("?")
  }

  public func readings(lines: [String], language: LanguageTag) async -> [TalkReading] {
    lines.isEmpty ? [] : fixed
  }
}
