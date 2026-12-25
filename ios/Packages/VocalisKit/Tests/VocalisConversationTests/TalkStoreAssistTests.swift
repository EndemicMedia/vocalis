import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

/// Answers ``impression`` only after ``release()``.
private actor GatedReader: ConversationReader {
  nonisolated var origin: ServiceOrigin { .fake }
  private var isOpen = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  func release() {
    isOpen = true
    for continuation in waiting { continuation.resume() }
    waiting = []
  }

  func read(lines: [String], language: LanguageTag) async -> ConversationReading { .unclear }

  func impression(of reply: String, after lines: [String], language: LanguageTag) async
    -> ReplyImpression?
  {
    if !isOpen { await withCheckedContinuation { waiting.append($0) } }
    return .direct
  }
}

@MainActor
@Suite("Talk store: notes, speaking mark and who spoke")
struct TalkStoreAssistTests {
  private func store(
    reader: (any ConversationReader)? = nil, input: FakeSpeechInput? = nil,
    tts: FakeTTSService = FakeTTSService(), level: ReadingLevel? = .standard
  ) -> TalkStore {
    TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks, readingLevel: level),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(rewrites: ["Could I have some water?"]), tts: tts,
        speechInput: input, reader: reader, sleep: { _ in }))
  }

  private func wait(until condition: () -> Bool) async {
    for _ in 0..<500 where !condition() {
      try? await Task.sleep(for: .milliseconds(2))
    }
  }

  @Test func speakWorksBeforeAnyNoteArrives() async {
    let reader = GatedReader()
    let tts = FakeTTSService()
    let store = store(reader: reader, tts: tts)
    store.draft = "water"
    store.showOtherWays()
    await wait { store.moment == .pick }
    #expect(store.moment == .pick)
    #expect(store.impressions.isEmpty)

    await reader.release()
    await store.settle()
    #expect(store.impressions["water"] == .direct)
    #expect(store.impressions["Could I have some water?"] == .direct)
    store.speakWording(nil)
    await store.settle()
    #expect(store.moment == .after)
  }

  @Test func aNewTurnDropsTheNotes() async {
    let store = store(reader: FakeConversationReader(impression: .warm))
    store.draft = "water"
    store.showOtherWays()
    await store.settle()
    #expect(!store.impressions.isEmpty)
    store.send(.cancel)
    store.send(.answerByVoice)
    #expect(store.impressions.isEmpty)
  }

  @Test(arguments: [nil, ReadingLevel.simple])
  func nothingIsReadWithoutTheUsersYes(level: ReadingLevel?) async {
    let store = store(reader: FakeConversationReader(impression: .warm), level: level)
    store.draft = "water"
    store.showOtherWays()
    await store.settle()
    #expect(store.impressions.isEmpty)

    store.setShowsReadings(true)
    await store.settle()
    #expect(!store.impressions.isEmpty)

    store.setShowsReadings(false)
    #expect(store.impressions.isEmpty)
  }

  @Test func thatWasMeClosesTheQuestionAndCanBeTakenBack() async {
    let input = FakeSpeechInput()
    let store = store(input: input)
    store.activate()
    store.start()
    await store.settle()
    await input.hear("Are you there?")
    await wait { !store.lines.isEmpty }
    let id = store.lines[0].id

    store.correctSpeaker(of: id, isMe: true)
    #expect(store.lines[0].speaker == .you)
    #expect(store.session.questions.isEmpty)

    store.correctSpeaker(of: id, isMe: false)
    #expect(store.lines[0].speaker == .them)
    #expect(store.session.questions.map(\.text) == ["Are you there?"])
  }

  @Test func theAppsOwnSentenceCannotBeGivenToAnotherPerson() async {
    let store = store()
    store.start()
    store.quickReply("Yes.", kind: .answer)
    store.correctSpeaker(of: store.lines[0].id, isMe: false)
    #expect(store.lines.map(\.speaker) == [.spokenByVocalis])
  }

  @Test func theSpeakingMarkFollowsTheSoundAndRestsWhileVocalisSpeaks() async {
    let input = FakeSpeechInput()
    let store = store(input: input)
    #expect(store.speakingNow == nil)
    store.activate()
    store.start()
    await store.settle()
    #expect(store.speakingNow == false)
    input.send(.level(0.2))
    await wait { store.speakingNow == true }
    #expect(store.speakingNow == true)
    store.quickReply("Yes.", kind: .aside)
    #expect(store.speakingNow == nil)
  }

  @Test func theSpeakingDetectorHoldsBetweenWords() {
    var detector = SpeakingDetector()
    let start = Date(timeIntervalSince1970: 0)
    let levels: [(Double, TimeInterval, Bool)] = [
      (0.001, 0, false), (0.2, 0.1, true), (0.001, 0.3, true), (0.001, 1.0, false),
    ]
    for (level, time, expected) in levels {
      let isSpeaking = detector.isSpeaking(level: level, at: start.addingTimeInterval(time))
      #expect(isSpeaking == expected, "at \(time)")
    }
  }
}
