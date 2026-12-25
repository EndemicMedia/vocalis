import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

@MainActor
@Suite("Message store")
struct MessageStoreTests {
  private static let message =
    "Hi! Are you still OK to help on Saturday? We start at 9. Also can you bring the big table? Let me know today please"

  private func store(
    rewrites: [String] = ["Yes, I can help on Saturday at 9."],
    failure: ExpansionError? = nil,
    reader: (any ConversationReader)? = FakeConversationReader(
      reading: ConversationReading(
        tone: .positive, style: .casual, askedIndex: 1, toneLineIndex: 0),
      impression: .clearPolite),
    tts: FakeTTSService = FakeTTSService()
  ) -> MessageStore {
    let message = MessageStore(
      language: .english,
      rephraser: FixedTalkRephraser(rewrites: rewrites, failure: failure),
      reader: reader, tts: tts)
    message.readsTone = true
    message.readsImpressions = true
    return message
  }

  @Test func switchedOffReadingsStayOff() async {
    let message = store()
    message.honor(
      ConversationSettings(readingLevel: .standard, hiddenReadings: [.tone, .style]))
    message.receive(Self.message)
    await message.settle()
    #expect(message.hiddenReadings == [.tone, .style])
    #expect(message.reading == nil)
  }

  @Test func theReaderIsNotAskedWithoutTheUsersYes() async {
    let reader = FakeConversationReader(impression: .warm)
    let message = MessageStore(
      language: .english, rephraser: FixedTalkRephraser(), reader: reader, tts: FakeTTSService())
    message.receive(Self.message)
    await message.settle()
    #expect(await reader.readLines.isEmpty)
    #expect(message.reading == nil)
  }

  @Test func splitsAMessageIntoSentencesAndKeepsTimes() {
    #expect(
      MessageSentences.split("Meet at 9.30 on Saturday. OK?\nBring tea!")
        == ["Meet at 9.30 on Saturday.", "OK?", "Bring tea!"])
  }

  @Test func aPastedMessageShowsWhatWasAskedAndHowItSounds() async {
    let message = store()
    message.receive(Self.message)
    await message.settle()
    #expect(message.isOpen)
    #expect(
      message.questions == [
        "Are you still OK to help on Saturday?", "Also can you bring the big table?",
      ])
    #expect(message.reading?.tone == .positive)
    #expect(message.reading?.style == .casual)
    #expect(message.toneReason == "Hi!")
  }

  @Test func theReaderGetsTheirSentencesAndNothingElse() async {
    let reader = FakeConversationReader()
    let message = store(reader: reader)
    message.receive("Can you come? Bring tea.")
    await message.settle()
    #expect(await reader.readLines == [["Can you come?", "Bring tea."]])
  }

  @Test func withoutAReaderTheQuestionsStillShowAndNoToneDoes() async {
    let message = store(reader: nil)
    message.receive("Can you come? Bring tea.")
    await message.settle()
    #expect(message.questions == ["Can you come?"])
    #expect(message.reading == nil)
  }

  @Test func anUnreadableMessageShowsNoReading() async {
    let message = store(reader: FakeConversationReader(availability: .unavailable(.systemTooOld)))
    message.receive(Self.message)
    await message.settle()
    #expect(message.reading == nil)
    #expect(message.hasMessage)
  }

  @Test func ownWordsComeFirstThenTheWordingsWithHowTheySound() async {
    let message = store(rewrites: ["Yes, I can help.", "I can help."])
    message.receive(Self.message)
    message.draft = "yes saturday ok"
    message.showOtherWays()
    await message.settle()
    #expect(message.wordings.map(\.text) == ["yes saturday ok", "Yes, I can help.", "I can help."])
    #expect(message.wordings.map(\.author) == [.you, .vocalis, .vocalis])
    #expect(message.wordings.map(\.impression) == [nil, .clearPolite, .clearPolite])
    #expect(!message.noOtherWays)
  }

  @Test func whenNoOtherWayIsFoundTheOwnWordsStay() async {
    let message = store(failure: .timedOut)
    message.draft = "yes saturday ok"
    message.showOtherWays()
    await message.settle()
    #expect(message.wordings.map(\.text) == ["yes saturday ok"])
    #expect(message.noOtherWays)
  }

  @Test func changeYourWordsBringsTheDraftBack() async {
    let message = store()
    message.draft = "yes saturday ok"
    message.showOtherWays()
    await message.settle()
    message.draft = ""
    message.changeWords()
    #expect(message.wordings.isEmpty)
    #expect(message.draft == "yes saturday ok")
  }

  @Test func pastingTheNextMessageReplacesTheMessageAndTheReply() async {
    let message = store()
    message.receive(Self.message)
    message.draft = "yes"
    message.showOtherWays()
    await message.settle()
    message.receive("Thanks!")
    await message.settle()
    #expect(message.received == "Thanks!")
    #expect(message.wordings.isEmpty)
    #expect(message.draft.isEmpty)
    #expect(message.questions.isEmpty)
  }

  @Test func closingClearsEverything() async {
    let message = store()
    message.receive(Self.message)
    message.draft = "yes"
    message.showOtherWays()
    await message.settle()
    message.markCopied("own")
    message.close()
    #expect(!message.isOpen)
    #expect(message.received == nil)
    #expect(message.sentences.isEmpty)
    #expect(message.reading == nil)
    #expect(message.wordings.isEmpty)
    #expect(message.draft.isEmpty)
    #expect(message.copiedID == nil)
  }

  @Test func aLateReadingAfterCloseIsDropped() async {
    let message = store()
    message.receive(Self.message)
    message.close()
    await message.settle()
    #expect(message.reading == nil)
  }

  @Test func speakingSaysExactlyTheWordingThatWasTapped() async {
    let tts = FakeTTSService()
    let message = store(tts: tts)
    message.draft = "yes saturday ok"
    message.showOtherWays()
    await message.settle()
    message.speak(message.wordings[1])
    await message.settle()
    let spoken = await tts.events.compactMap {
      if case .speak(let utterance) = $0 { utterance.text } else { nil }
    }
    #expect(spoken == ["Yes, I can help on Saturday at 9."])
    #expect(!message.isSpeaking)
  }

  @Test func endingTheConversationClearsTheMessage() async {
    let input = FakeSpeechInput()
    let talk = TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(), tts: FakeTTSService(), speechInput: input,
        sleep: { _ in }))
    talk.activate()
    talk.start()
    await input.hear("Do you want water?")
    for _ in 0..<500 where talk.lines.isEmpty {
      await talk.settle()
      try? await Task.sleep(for: .milliseconds(2))
    }
    #expect(!talk.lines.isEmpty)
    talk.message.receive(Self.message)
    talk.send(.askEnd)
    talk.confirmEnd()
    #expect(talk.phase == .ended)
    #expect(talk.message.received == nil)
    #expect(!talk.message.isOpen)
  }

  @Test func stoppingAndSpeakingAgainKeepsTheStopControlWhileTheNewSentenceSpeaks() async throws {
    let tts = FakeTTSService(speechDuration: .seconds(60))
    let message = store(tts: tts)
    message.draft = "yes saturday ok"
    message.showOtherWays()
    await message.settle()
    message.speak(message.wordings[0])
    await tts.waitUntilSpeaking()
    message.stopVoice()
    message.speak(message.wordings[1])
    // The first sentence ends because it was stopped. That is not the end of
    // the second, so Stop must still be there for it.
    try await Task.sleep(for: .milliseconds(200))
    #expect(message.isSpeaking)
    message.stopVoice()
    await message.settle()
    #expect(!message.isSpeaking)
    #expect(await tts.speakingState == .idle)
  }

  @Test func theirMessageGoesWhenTheDeviceLocksButWhatTheUserWroteStays() async {
    let talk = TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(rewrites: ["Yes, I can."]), tts: FakeTTSService(),
        sleep: { _ in }))
    talk.message.receive(Self.message)
    talk.message.draft = "yes saturday ok"
    talk.message.showOtherWays()
    await talk.message.settle()
    talk.send(.deviceLocked)
    #expect(talk.message.received == nil)
    #expect(talk.message.sentences.isEmpty)
    #expect(talk.message.questions.isEmpty)
    #expect(talk.message.reading == nil)
    #expect(talk.message.wordings.first?.text == "yes saturday ok")
  }

  @Test func aToneReadingThatArrivesAfterTheLockIsDropped() async {
    let message = store()
    message.receive(Self.message)
    message.forgetTheirMessage()
    await message.settle()
    #expect(message.reading == nil)
    #expect(message.received == nil)
  }
}
