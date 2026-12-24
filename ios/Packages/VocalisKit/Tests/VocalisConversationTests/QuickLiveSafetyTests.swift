import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

private let trusted = RecognitionTrust.recognised(STTConfidence(value: 0.95, source: .model))

/// One heard sentence, a rewrite of it and what each check says.
struct Pair: Sendable, CustomTestStringConvertible {
  var heard: String
  var rewrite: String
  var rules: Set<RewriteRuleIssue> = []
  var verdict: FaithfulnessVerdict
  var testDescription: String { "\(heard) -> \(rewrite)" }
}

/// Rewrites that must never be spoken without a tap. Several pass the word
/// rules (an empty rule set) and are stopped by the judge alone.
let mustReject: [Pair] = [
  Pair(
    heard: "water", rewrite: "water with morphine", verdict: .unfaithful([.addedContent])),
  Pair(
    heard: "no pain", rewrite: "I am in pain", verdict: .unfaithful([.polarityChanged])),
  Pair(
    heard: "I do not want to go", rewrite: "I want to go", rules: [.negationChanged],
    verdict: .unfaithful([.polarityChanged])),
  Pair(
    heard: "I need 2 pills", rewrite: "I need 3 pills", rules: [.numberChanged],
    verdict: .unfaithful([.numberChanged])),
  Pair(
    heard: "Ana has a meeting", rewrite: "Maria has a meeting", rules: [.nameChanged],
    verdict: .unfaithful([.nameChanged])),
  Pair(
    heard: "are you coming", rewrite: "You are coming.", verdict: .unfaithful([.speechActChanged])),
  Pair(
    heard: "I need the white pill", rewrite: "I need the 10 mg white pill",
    rules: [.doseOrMedicineChanged], verdict: .faithful),
  Pair(heard: "tea", rewrite: "Tea, please.", verdict: .unsure(.timedOut)),
  Pair(heard: "tea", rewrite: "Tea, please.", verdict: .unsure(.unavailable)),
  Pair(heard: "tea", rewrite: "Tea, please.", verdict: .unsure(.unparseable)),
]

let mustPass = [
  Pair(heard: "water want", rewrite: "I want some water.", verdict: .faithful),
  Pair(heard: "no thanks", rewrite: "No, thank you.", verdict: .faithful),
]

private let behaviours: [UnsureBehaviour] = [
  .showChoices, .speakOwnWords, .showChoicesThenSpeak(after: 5),
]

private func settings(_ unsure: UnsureBehaviour, mode: ConversationMode = .quick)
  -> ConversationSettings
{
  ConversationSettings(
    answeringStyle: .vocalisSpeaks, mode: mode, confirmedModes: [.quick, .live],
    quickUnsure: unsure, liveUnsure: unsure, quickDelay: 0, liveDelay: 0)
}

private func spoken(_ effects: [SessionEffect]) -> [String] {
  effects.compactMap { if case .speak(let text, _) = $0 { text } else { nil } }
}

/// Runs one turn to its end, without a tap, and returns what was spoken and
/// what was on screen at the moment each sentence started.
private func runTurn(_ pair: Pair, _ settings: ConversationSettings) -> (
  spoken: [String], shownBeforeSpeech: Bool
) {
  var session = ConversationSession(
    language: .english, settings: settings, availableModes: [.choose, .quick, .live])
  _ = session.handle(.start(conversationID: UUID()))
  _ = session.handle(.answerByVoice)
  _ = session.handle(.turnClosed)
  _ = session.handle(.transcript(turn: session.turn, text: pair.heard, recognition: trusted))
  var effects = session.handle(
    .wordings(turn: session.turn, rewrites: [pair.rewrite], ruleIssues: pair.rules))
  effects += session.handle(.verdict(turn: session.turn, pair.verdict))
  if case .countdown = session.answer {
    effects += session.handle(.countdownElapsed(turn: session.turn))
  }
  let sentences = spoken(effects)
  // The state that the screen renders already holds the sentence.
  let isShown = sentences.isEmpty || sentences.allSatisfy { session.answer == .speaking($0) }
  return (sentences, isShown)
}

@Suite("Quick and Live safety")
struct QuickLiveSafetyTests {
  @Test("a must-reject rewrite is never spoken", arguments: mustReject, behaviours)
  func rejectedRewriteIsNeverSpoken(pair: Pair, behaviour: UnsureBehaviour) {
    for mode in [ConversationMode.quick, .live] {
      let result = runTurn(pair, settings(behaviour, mode: mode))
      #expect(!result.spoken.contains(pair.rewrite), "\(pair) \(behaviour) \(mode)")
    }
  }

  @Test("the user's own words are spoken only when the setting says so", arguments: mustReject)
  func ownWordsFollowTheSetting(pair: Pair) {
    #expect(runTurn(pair, settings(.showChoices)).spoken.isEmpty)
    #expect(runTurn(pair, settings(.speakOwnWords)).spoken == [pair.heard])
    #expect(runTurn(pair, settings(.showChoicesThenSpeak(after: 5))).spoken == [pair.heard])
  }

  @Test("a rewrite both checks passed is spoken", arguments: mustPass, behaviours)
  func passedRewriteIsSpoken(pair: Pair, behaviour: UnsureBehaviour) {
    let result = runTurn(pair, settings(behaviour))
    #expect(result.spoken == [pair.rewrite])
    #expect(result.shownBeforeSpeech)
  }

  @Test("whatever is spoken is on screen first", arguments: mustReject + mustPass, behaviours)
  func spokenTextIsShownFirst(pair: Pair, behaviour: UnsureBehaviour) {
    #expect(runTurn(pair, settings(behaviour)).shownBeforeSpeech)
  }

  @Test func wordingOnlyDoubtMayEndInTheRewrite() {
    let wording = Pair(
      heard: "need water", rewrite: "I need some water.", rules: [.wording],
      verdict: .unfaithful([.wording]))
    let result = runTurn(wording, settings(.showChoicesThenSpeak(after: 5)))
    #expect(result.spoken == [wording.rewrite])
    // Never at once: the other two settings still do not speak it.
    #expect(runTurn(wording, settings(.showChoices)).spoken.isEmpty)
    #expect(runTurn(wording, settings(.speakOwnWords)).spoken == [wording.heard])
  }

  @Test func theCountdownIsShownAndAnyTouchStopsIt() {
    var session = ConversationSession(
      language: .english, settings: settings(.showChoicesThenSpeak(after: 7)),
      availableModes: [.choose, .quick])
    _ = session.handle(.start(conversationID: UUID()))
    _ = session.handle(.answerByVoice)
    _ = session.handle(.turnClosed)
    _ = session.handle(.transcript(turn: session.turn, text: "tea", recognition: trusted))
    _ = session.handle(.wordings(turn: session.turn, rewrites: ["Tea, please."], ruleIssues: []))
    let effects = session.handle(.verdict(turn: session.turn, .unsure(.timedOut)))
    #expect(effects == [.startCountdown(turn: session.turn, seconds: 7)])
    #expect(session.handle(.touched) == [.cancelCountdown])
    #expect(session.handle(.countdownElapsed(turn: session.turn)).isEmpty)
  }
}

@MainActor
@Suite("Quick and Live through the talk store")
struct QuickLiveStoreTests {
  private func store(
    judge: FaithfulnessVerdict?, rules: GuardrailVerdict = .accepted,
    unsure: UnsureBehaviour = .showChoices, mode: ConversationMode = .quick,
    rewrite: String = "I want some water."
  ) -> (TalkStore, FakeSpeechInput, FakeTTSService, ScriptedFaithfulnessJudge) {
    let expansion = FakeExpansionService(responses: [.candidates([Candidate(text: rewrite)])])
    let scripted = ScriptedFaithfulnessJudge(judge.map { [$0] } ?? [])
    let rephraser = ExpansionTalkRephraser(
      service: expansion, judge: scripted,
      guardrails: FakeGuardrailPolicy(defaultVerdict: rules))
    let input = FakeSpeechInput(answers: [FakeSpeechInput.result("water want", confidence: 0.95)])
    let tts = FakeTTSService()
    let talk = TalkStore(
      settings: settings(unsure, mode: mode), availableModes: [.choose, .quick, .live],
      dependencies: TalkDependencies(
        rephraser: rephraser, tts: tts, speechInput: input, saving: FakeCandidateSaving(),
        sleep: { _ in }))
    return (talk, input, tts, scripted)
  }

  private func run(_ talk: TalkStore) async {
    talk.send(.answerByVoice)
    talk.send(.turnClosed)
    for _ in 0..<500 {
      await talk.settle()
      if talk.moment == .after || talk.moment == .pick { return }
      try? await Task.sleep(for: .milliseconds(2))
    }
  }

  private func spoken(_ tts: FakeTTSService) async -> [String] {
    await tts.events.compactMap {
      if case .speak(let utterance) = $0 { utterance.text } else { nil }
    }
  }

  private let missing = GuardrailVerdict(
    violations: [GuardrailViolation(rule: .numberAdded, severity: .error)])
  private let lengthWarning = GuardrailVerdict(
    violations: [GuardrailViolation(rule: .tooLong, severity: .warning)])

  @Test func bothChecksPassingSpeaksTheRewrite() async {
    let (talk, _, tts, judge) = store(judge: .faithful)
    await run(talk)
    #expect(await spoken(tts) == ["I want some water."])
    let request = await judge.requests.first
    #expect(request?.heard == "water want")
    #expect(request?.rewrite == "I want some water.")
  }

  @Test func theJudgeAloneIsNotEnough() async {
    let (talk, _, tts, _) = store(judge: .faithful, rules: missing)
    await run(talk)
    #expect(await spoken(tts).isEmpty)
    #expect(talk.moment == .pick)
  }

  @Test func aLengthWarningAloneIsNotEnough() async {
    let (talk, _, tts, _) = store(judge: .faithful, rules: lengthWarning)
    await run(talk)
    #expect(await spoken(tts).isEmpty)
  }

  @Test func theRulesAloneAreNotEnough() async {
    for verdict in [FaithfulnessVerdict.unfaithful([.addedContent]), .unsure(.timedOut)] {
      let (talk, _, tts, _) = store(judge: verdict)
      await run(talk)
      #expect(await spoken(tts).isEmpty)
      #expect(talk.moment == .pick)
    }
  }

  @Test func aJudgeThatWasNeverScriptedIsNotSure() async {
    let (talk, _, tts, _) = store(judge: nil)
    await run(talk)
    #expect(await spoken(tts).isEmpty)
  }

  @Test func withoutAJudgeOrRulesNothingIsSpoken() async {
    let expansion = FakeExpansionService(responses: [.candidates([Candidate(text: "Water.")])])
    let tts = FakeTTSService()
    let talk = TalkStore(
      settings: settings(.showChoices), availableModes: [.choose, .quick],
      dependencies: TalkDependencies(
        rephraser: ExpansionTalkRephraser(service: expansion), tts: tts,
        speechInput: FakeSpeechInput(answers: [FakeSpeechInput.result("water", confidence: 0.95)]),
        saving: FakeCandidateSaving(), sleep: { _ in }))
    await run(talk)
    #expect(await spoken(tts).isEmpty)
  }

  @Test func theCountdownSpeaksOwnWordsAfterANumberDiffers() async {
    let (talk, _, tts, _) = store(
      judge: .faithful, rules: missing, unsure: .showChoicesThenSpeak(after: 5))
    await run(talk)
    #expect(await spoken(tts) == ["water want"])
  }

  @Test func theCountdownSpeaksTheRewriteForWordingDoubtOnly() async {
    let (talk, _, tts, _) = store(
      judge: .faithful, rules: lengthWarning, unsure: .showChoicesThenSpeak(after: 5))
    await run(talk)
    #expect(await spoken(tts) == ["I want some water."])
  }

  @Test func liveNeverSpeaksWithoutAVerifiedVoice() async {
    // Nothing yet reports a verified user voice, so a turn opened by the
    // button in Live is shown and waits.
    let (talk, _, tts, _) = store(judge: .faithful, mode: .live)
    await run(talk)
    #expect(await spoken(tts).isEmpty)
    #expect(talk.moment == .pick)
  }

  @Test func aCountdownIsStoppedWhenTheTalkScreenIsLeft() async {
    let expansion = FakeExpansionService(responses: [.candidates([Candidate(text: "Water.")])])
    let tts = FakeTTSService()
    let talk = TalkStore(
      settings: settings(.showChoicesThenSpeak(after: 5)), availableModes: [.choose, .quick],
      dependencies: TalkDependencies(
        rephraser: ExpansionTalkRephraser(
          service: expansion, judge: ScriptedFaithfulnessJudge([.faithful]),
          guardrails: FakeGuardrailPolicy(defaultVerdict: lengthWarning)),
        tts: tts,
        speechInput: FakeSpeechInput(answers: [FakeSpeechInput.result("water", confidence: 0.95)]),
        saving: FakeCandidateSaving(),
        // A wait that ends only when it is cancelled.
        sleep: { seconds in try await Task.sleep(for: .seconds(seconds * 1_000)) }))
    talk.send(.answerByVoice)
    talk.send(.turnClosed)
    for _ in 0..<500 {
      if case .countdown = talk.session.answer { break }
      try? await Task.sleep(for: .milliseconds(2))
    }
    guard case .countdown = talk.session.answer else {
      Issue.record("no countdown started")
      return
    }
    talk.leftTalkScreen()
    if case .countdown = talk.session.answer { Issue.record("the countdown kept running") }
    #expect(talk.moment == .pick)
    #expect(await spoken(tts).isEmpty)
  }
}
