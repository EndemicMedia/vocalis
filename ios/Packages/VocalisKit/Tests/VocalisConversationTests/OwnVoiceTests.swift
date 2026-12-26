import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

/// Rule 3 of who spoke (`18` section 6.5), with fixture levels.
@MainActor
@Suite("Own voice level")
struct OwnVoiceTests {
  private static let near = [0.002, 0.3, 0.32, 0.34, 0.3, 0.31, 0.003]
  private static let far = [0.002, 0.05, 0.06, 0.05, 0.04, 0.05, 0.003]

  @Test func theThresholdComesFromTheSpeechFramesOfASample() throws {
    let threshold = try #require(OwnVoice.threshold(fromSample: Self.near))
    #expect(OwnVoice.isProbablyUser(levels: Self.near, threshold: threshold))
    #expect(!OwnVoice.isProbablyUser(levels: Self.far, threshold: threshold))
  }

  @Test func silenceAndNoThresholdSayNothing() {
    #expect(OwnVoice.threshold(fromSample: [0.001, 0.002, 0.001]) == nil)
    #expect(!OwnVoice.isProbablyUser(levels: Self.near, threshold: nil))
    #expect(!OwnVoice.isProbablyUser(levels: [], threshold: 0.1))
  }

  private func store(threshold: Double?) -> (TalkStore, FakeSpeechInput) {
    let input = FakeSpeechInput()
    let store = TalkStore(
      settings: ConversationSettings(
        answeringStyle: .vocalisSpeaks, ownVoiceLevel: threshold),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(), tts: FakeTTSService(), speechInput: input,
        sleep: { _ in }))
    return (store, input)
  }

  private func wait(_ store: TalkStore, until condition: () -> Bool) async {
    for _ in 0..<500 {
      await store.settle()
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(2))
    }
  }

  private func hear(_ text: String, levels: [Double], id: Int, on input: FakeSpeechInput) {
    let turn = SpeechTurn(id: id, kind: .heard)
    input.send(.started(turn))
    for level in levels { input.send(.level(level)) }
    input.send(.closed(turn, .silence))
    input.send(.transcript(turn, FakeSpeechInput.result(text)))
  }

  @Test func aLoudCloseLineIsProbablyYouAndAsksNothing() async {
    let (store, input) = store(threshold: 0.2)
    store.activate()
    store.start()
    await wait(store) { store.isMicrophoneOn }
    hear("Is Friday fine?", levels: Self.near, id: 101, on: input)
    hear("Can you come?", levels: Self.far, id: 102, on: input)
    await wait(store) { store.lines.count == 2 }
    #expect(store.lines.map(\.speaker) == [.probablyYou, .them])
    #expect(store.session.questions.map(\.text) == ["Can you come?"])

    store.correctSpeaker(of: store.lines[0].id, isMe: false)
    #expect(store.lines[0].speaker == .them)
    #expect(store.session.partner.lines.contains("Is Friday fine?"))
  }

  @Test func forgettingTheLevelMakesEveryHeardLineTheirsAgain() async {
    let (store, input) = store(threshold: 0.2)
    store.activate()
    store.forgetVoiceLevel()
    #expect(store.settings.ownVoiceLevel == nil)
    store.start()
    await wait(store) { store.isMicrophoneOn }
    hear("Hello.", levels: Self.near, id: 101, on: input)
    await wait(store) { !store.lines.isEmpty }
    #expect(store.lines.map(\.speaker) == [.them])
  }

  @Test func withoutALearnedLevelEveryHeardLineIsTheirs() async {
    let (store, input) = store(threshold: nil)
    store.activate()
    store.start()
    await wait(store) { store.isMicrophoneOn }
    hear("Hello.", levels: Self.near, id: 101, on: input)
    await wait(store) { !store.lines.isEmpty }
    #expect(store.lines.map(\.speaker) == [.them])
  }

  @Test func learningTheLevelStoresItAndDropsTheRecording() async {
    let (store, input) = store(threshold: nil)
    store.startVoiceLevelSample()
    #expect(store.hearing == .listeningToYou)
    await wait(store) { store.isMicrophoneOn || store.voiceLevelSample == .listening }
    await store.settle()
    for level in Self.near { input.send(.level(level)) }
    await wait(store) { store.level == Self.near.last }
    store.finishVoiceLevelSample()
    await store.settle()
    #expect(store.settings.ownVoiceLevel != nil)
    #expect(store.voiceLevelSample == .idle)
    #expect(store.lines.isEmpty)
    #expect(await input.calls.contains(.discard))
  }

  @Test func startingAConversationCancelsTheSample() async {
    let (store, _) = store(threshold: nil)
    store.startVoiceLevelSample()
    store.start()
    await store.settle()
    #expect(store.voiceLevelSample == .idle)
    #expect(store.settings.ownVoiceLevel == nil)
  }
}
