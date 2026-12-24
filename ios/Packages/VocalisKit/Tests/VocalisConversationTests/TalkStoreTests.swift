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
    let input: FakeSpeechInput
    let tts: FakeTTSService
    let saving: FakeCandidateSaving
  }

  private func parts(
    rephraser: any TalkRephrasing = FixedTalkRephraser(rewrites: ["Could I have some water?"]),
    settings: ConversationSettings = ConversationSettings(answeringStyle: .vocalisSpeaks),
    availableModes: Set<ConversationMode> = [.choose],
    answers: [STTResult] = [FakeSpeechInput.result("water want")],
    readiness: SpeechReadiness = .ready,
    reader: (any ConversationReader)? = nil,
    repository: (any SettingsRepository)? = nil
  ) -> Parts {
    let input = FakeSpeechInput(readiness: readiness, answers: answers)
    let tts = FakeTTSService()
    let saving = FakeCandidateSaving()
    let store = TalkStore(
      settings: settings, availableModes: availableModes,
      dependencies: TalkDependencies(
        rephraser: rephraser, tts: tts, speechInput: input, reader: reader, saving: saving,
        settings: repository, sleep: { _ in }))
    return Parts(store: store, input: input, tts: tts, saving: saving)
  }

  /// Speech input events arrive on their own; wait for their effect.
  private func wait(_ store: TalkStore, until condition: () -> Bool) async {
    for _ in 0..<500 {
      await store.settle()
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(2))
    }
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
    await wait(p.store) { p.store.moment == .pick }
    #expect(p.store.moment == .pick)
    #expect(p.store.currentOwnWords == "water want")
    #expect(await p.input.calls == [.startListening(.english), .startAnswer(.english), .done])
  }

  @Test func silenceIsNothingHeard() async {
    let p = parts(answers: [])
    p.store.send(.answerByVoice)
    p.store.send(.turnClosed)
    await wait(p.store) { p.store.moment == .nothingHeard }
    #expect(p.store.moment == .nothingHeard)
    // Without listening, the input releases the microphone itself after the turn.
    #expect(await p.input.calls == [.startAnswer(.english), .done])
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
      answers: [FakeSpeechInput.result("water want", confidence: 0.95)])
    good.store.send(.answerByVoice)
    good.store.send(.turnClosed)
    await wait(good.store) { good.store.moment == .after }
    #expect(await spoken(good.tts) == ["Could I have some water?"])

    let unsure = parts(
      rephraser: FixedTalkRephraser(rewrites: ["Tea, please."], verdict: .unsure(.unavailable)),
      settings: settings, availableModes: [.quick])
    unsure.store.send(.answerByVoice)
    unsure.store.send(.turnClosed)
    await wait(unsure.store) { unsure.store.moment == .pick }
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
    await p.input.hear("Do you want water?")
    await wait(p.store) { p.store.moment == .theyAsk }
    #expect(p.store.moment == .theyAsk)
    #expect(p.store.lines.map(\.text) == ["Do you want water?"])
    p.store.send(.askEnd)
    p.store.confirmEnd()
    await p.store.settle()
    #expect(p.store.phase == .ended)
    #expect(p.store.lines.isEmpty)
  }

  @Test func doneByTheInputClosesTheAnswerOnce() async {
    let p = parts()
    p.store.send(.answerByVoice)
    await wait(p.store) { p.store.moment == .hearing }
    // Silence ends the turn inside the input.
    await p.input.done()
    await wait(p.store) { p.store.moment == .pick }
    #expect(p.store.currentOwnWords == "water want")
    #expect(await p.input.calls == [.startAnswer(.english), .done])
  }

  @Test func cancellingACapturedAnswerDiscardsIt() async {
    let p = parts()
    p.store.send(.answerByVoice)
    p.store.send(.cancel)
    await p.store.settle()
    #expect(await p.input.calls == [.startAnswer(.english), .discard])
    #expect(p.store.moment == .listen)
    #expect(!p.store.isWaitingForTranscript)
  }

  @Test func pauseAndEndTurnTheMicrophoneOff() async {
    let p = parts()
    p.store.start()
    p.store.send(.pause)
    p.store.send(.resume)
    p.store.send(.pause)
    await p.store.settle()
    #expect(
      await p.input.calls == [
        .startListening(.english), .pauseListening, .startListening(.english), .pauseListening,
      ])
  }

  @Test func anInterruptionPausesAndDoesNotRestart() async {
    let p = parts()
    p.store.start()
    await wait(p.store) { p.store.isMicrophoneOn }
    p.input.send(.interrupted)
    await wait(p.store) { p.store.phase == .paused }
    #expect(p.store.phase == .paused)
    #expect(await p.input.calls == [.startListening(.english)])
  }

  @Test func accessIsExplainedThenAskedAndListeningStarts() async {
    let p = parts(readiness: .needsPermission)
    p.store.start()
    await p.store.settle()
    #expect(p.store.speechProblem == .needsPermission)
    #expect(p.store.phase == .paused)
    #expect(await !p.input.calls.contains(.requestAccess))
    p.store.allowSpeech()
    await wait(p.store) { p.store.phase == .listening }
    #expect(p.store.speechProblem == nil)
    #expect(await p.input.calls.filter { $0 == .startListening(.english) }.count == 2)
  }

  @Test func aRefusedMicrophoneKeepsTypingAndSpeaking() async {
    let p = parts(readiness: .microphoneDenied)
    p.store.send(.answerByVoice)
    await p.store.settle()
    #expect(p.store.speechProblem == .microphoneDenied)
    #expect(p.store.moment == .listen)
    p.store.draft = "water"
    p.store.speakDraft()
    await p.store.settle()
    #expect(await spoken(p.tts) == ["water"])
  }

  @Test func theReaderGivesReadingsAndFindsAQuestion() async {
    let reader = FakeConversationReader(
      reading: ConversationReading(tone: .negative, style: .casual, askedIndex: 0, toneLineIndex: 0)
    )
    let p = parts(reader: reader)
    p.store.start()
    await p.input.hear("Tell me where you were")
    await wait(p.store) { p.store.reading != nil }
    #expect(p.store.reading?.tone == .negative)
    #expect(p.store.readingReason == "Tell me where you were")
    #expect(p.store.moment == .theyAsk)
    p.store.send(.askEnd)
    p.store.confirmEnd()
    await p.store.settle()
    #expect(p.store.reading == nil)
  }

  @Test func storedChoicesAreLoadedAndChangesKept() async throws {
    let repository = FakeSettingsRepository(
      conversation: ConversationSettings(answeringStyle: .iSayIt))
    _ = try await repository.setProfileBasics(
      ProfileBasics(primaryLanguage: .brazilianPortuguese))
    let p = parts(settings: ConversationSettings(), repository: repository)
    await p.store.load()
    #expect(p.store.settings.answeringStyle == .iSayIt)
    #expect(p.store.language == .brazilianPortuguese)
    var changed = p.store.settings
    changed.cannotTalkNow = true
    p.store.apply(changed)
    await p.store.settle()
    #expect(try await repository.conversationSettings().cannotTalkNow)
  }

  @Test func cancelledWordsStayRetryable() async {
    let expansion = FakeExpansionService(responses: [.hang])
    let p = parts(rephraser: ExpansionTalkRephraser(service: expansion))
    p.store.draft = "water"
    p.store.showOtherWays()
    p.store.send(.cancel)
    await p.store.settle()
    #expect(p.store.cancelledWords == "water")
  }

  @Test func speechHoldsTheMicrophoneWhileItPlays() async throws {
    let input = FakeSpeechInput()
    let tts = FakeTTSService()
    let voice = HalfDuplexTTSService(base: tts, input: input)
    try await voice.speak(TTSUtterance(text: "Hello", language: .english))
    #expect(await input.calls == [.setHeld(true), .setHeld(false)])
    await #expect(throws: TTSError.self) {
      try await voice.speak(TTSUtterance(text: " ", language: .english))
    }
    #expect(await input.calls.last == .setHeld(false))
  }
}
