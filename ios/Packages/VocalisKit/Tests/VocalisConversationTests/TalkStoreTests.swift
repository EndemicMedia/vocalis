import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

@MainActor
@Suite("Talk store")
struct TalkStoreTests {
  private struct Parts {
    let store: TalkStore
    let input: ScriptedSpeechInput
    let tts: FakeTTSService
    let saving: FakeCandidateSaving
  }

  private func parts(
    rephraser: any TalkRephrasing = FixedTalkRephraser(rewrites: ["Could I have some water?"]),
    settings: ConversationSettings = ConversationSettings(answeringStyle: .vocalisSpeaks),
    availableModes: Set<ConversationMode> = [.choose],
    transcripts: [TalkTranscript] = [TalkTranscript(text: "water want")]
  ) -> Parts {
    let input = ScriptedSpeechInput(transcripts: transcripts)
    let tts = FakeTTSService()
    let saving = FakeCandidateSaving()
    let store = TalkStore(
      settings: settings, availableModes: availableModes,
      dependencies: TalkDependencies(
        rephraser: rephraser, tts: tts, speechInput: input, saving: saving,
        sleep: { _ in }))
    return Parts(store: store, input: input, tts: tts, saving: saving)
  }

  private func spoken(_ tts: FakeTTSService) async -> [String] {
    await tts.events.compactMap {
      if case .speak(let utterance) = $0 { utterance.text } else { nil }
    }
  }

  @Test func typedTextGivesWordingsAndTheTapSpeaks() async {
    let p = parts()
    p.store.draft = "water"
    p.store.showOtherWays()
    await p.store.settle()
    #expect(p.store.moment == .pick)
    #expect(p.store.currentOwnWords == "water")
    #expect(p.store.wordingText(0) == "Could I have some water?")
    p.store.speakShown(0)
    await p.store.settle()
    #expect(await spoken(p.tts) == ["Could I have some water?"])
    #expect(p.store.moment == .after)
  }

  @Test func aSpokenAnswerIsTranscribedAndOffered() async {
    let p = parts()
    p.store.start()
    p.store.send(.answerByVoice)
    #expect(p.store.hearing == .listening)
    p.store.send(.turnClosed)
    await p.store.settle()
    #expect(p.store.moment == .pick)
    #expect(p.store.currentOwnWords == "water want")
    #expect(await p.input.microphone == [.conversation])
  }

  @Test func silenceIsNothingHeard() async {
    let p = parts(transcripts: [])
    p.store.send(.answerByVoice)
    p.store.send(.turnClosed)
    await p.store.settle()
    #expect(p.store.moment == .nothingHeard)
    #expect(await p.input.microphone == [.answerOnly, .off])
  }

  @Test func aFailedRephrasingKeepsTheOwnWords() async {
    let p = parts(rephraser: FixedTalkRephraser(failure: .modelUnavailable))
    p.store.draft = "water"
    p.store.showOtherWays()
    await p.store.settle()
    #expect(p.store.moment == .pick)
    #expect(p.store.compositionError == .modelUnavailable)
    p.store.speakWording(nil)
    await p.store.settle()
    #expect(await spoken(p.tts) == ["water"])
  }

  @Test func someoneWhoSaysItThemselvesGetsItLarge() async {
    let p = parts(settings: ConversationSettings(answeringStyle: .iSayIt))
    p.store.start()
    p.store.quickReply("Yes.", kind: .answer)
    #expect(p.store.session.answer == .showingLarge("Yes.", nil))
    p.store.iSaidIt()
    await p.store.settle()
    #expect(await spoken(p.tts).isEmpty)
    #expect(p.store.lines.map(\.speaker) == [.you])
  }

  @Test func speakOnShowLargeIsAloudForSomeoneWhoUsuallySaysIt() async {
    let p = parts(settings: ConversationSettings(answeringStyle: .iSayIt))
    p.store.quickReply("Yes.", kind: .answer)
    p.store.send(.speakAloud("Yes."))
    await p.store.settle()
    #expect(await spoken(p.tts) == ["Yes."])
  }

  @Test func quickSpeaksAfterTheDelayOnlyWhenChecksPass() async {
    let settings = ConversationSettings(
      answeringStyle: .vocalisSpeaks, mode: .quick, confirmedModes: [.quick])
    let good = parts(
      settings: settings, availableModes: [.quick],
      transcripts: [
        TalkTranscript(
          text: "water want",
          recognition: .recognised(STTConfidence(value: 0.95, source: .model)))
      ])
    good.store.send(.answerByVoice)
    good.store.send(.turnClosed)
    await good.store.settle()
    #expect(await spoken(good.tts) == ["Could I have some water?"])

    let unsure = parts(
      rephraser: FixedTalkRephraser(rewrites: ["Tea, please."], verdict: .unsure(.unavailable)),
      settings: settings, availableModes: [.quick])
    unsure.store.send(.answerByVoice)
    unsure.store.send(.turnClosed)
    await unsure.store.settle()
    #expect(await spoken(unsure.tts).isEmpty)
    #expect(unsure.store.moment == .pick)
  }

  @Test func cancellingARequestLeavesNoLateResult() async {
    let expansion = FakeExpansionService(responses: [.hang])
    let p = parts(rephraser: ExpansionTalkRephraser(service: expansion))
    p.store.draft = "water"
    p.store.showOtherWays()
    p.store.send(.cancel)
    await p.store.settle()
    #expect(p.store.moment == .listen)
    #expect(p.store.rewrites.isEmpty)
  }

  @Test func heardLinesLeaveWhenTheConversationEnds() async {
    let p = parts()
    p.store.activate()
    p.store.start()
    p.input.send(.partnerLine("Do you want water?"))
    for _ in 0..<1_000 where p.store.moment != .theyAsk { await Task.yield() }
    try? await Task.sleep(for: .milliseconds(50))
    #expect(p.store.moment == .theyAsk)
    #expect(p.store.lines.map(\.text) == ["Do you want water?"])
    p.store.send(.askEnd)
    p.store.confirmEnd()
    await p.store.settle()
    #expect(p.store.phase == .ended)
    #expect(p.store.lines.isEmpty)
  }
}
