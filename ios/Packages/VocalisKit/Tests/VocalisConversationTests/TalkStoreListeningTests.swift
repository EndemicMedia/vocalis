import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation

@MainActor
@Suite("Talk store: listening and saving")
struct TalkStoreListeningTests {
  private struct Parts {
    let store: TalkStore
    let tts: FakeTTSService
    let history: FakeHistoryRepository
  }

  private func parts(readiness: SpeechReadiness = .ready) -> Parts {
    let tts = FakeTTSService()
    let history = FakeHistoryRepository(entries: [])
    let store = TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(), tts: tts,
        speechInput: FakeSpeechInput(readiness: readiness),
        saving: FakeCandidateSaving(), conversations: history, sleep: { _ in }))
    return Parts(store: store, tts: tts, history: history)
  }

  private func waitUntilPaused(_ store: TalkStore) async {
    for _ in 0..<500 {
      await store.settle()
      if store.phase == .paused { return }
      try? await Task.sleep(for: .milliseconds(2))
    }
  }

  // MARK: Screen kept awake

  @Test func theScreenStaysOnOnlyWhileListening() async {
    let p = parts()
    var changes: [Bool] = []
    p.store.onKeepScreenAwakeChange = { changes.append($0) }
    #expect(!p.store.keepsScreenAwake)

    p.store.start()
    #expect(p.store.keepsScreenAwake)

    p.store.enteredBackground()
    #expect(!p.store.keepsScreenAwake)

    p.store.send(.resume)
    #expect(p.store.keepsScreenAwake)

    p.store.send(.pause)
    #expect(!p.store.keepsScreenAwake)
    #expect(changes == [true, false, true, false])
  }

  @Test func faceToFaceKeepsTheScreenOnWhilePausedUntilTalkIsLeft() {
    let p = parts()
    p.store.view = .faceToFace
    p.store.activate()
    p.store.start()
    p.store.send(.pause)
    #expect(p.store.keepsScreenAwake)

    p.store.leftTalkScreen()
    #expect(!p.store.keepsScreenAwake)
  }

  @Test func theScreenIsReleasedWhenListeningFailsToStart() async {
    let p = parts(readiness: .microphoneDenied)
    p.store.start()
    await waitUntilPaused(p.store)
    #expect(p.store.phase == .paused)
    #expect(!p.store.keepsScreenAwake)
  }

  @Test func theScreenIsReleasedWhenTheConversationEnds() async {
    let p = parts()
    p.store.start()
    p.store.quickReply("Yes.", kind: .answer)
    p.store.send(.askEnd)
    p.store.confirmEnd()
    await p.store.settle()
    #expect(!p.store.keepsScreenAwake)
  }

  // MARK: No empty conversation

  @Test func listeningThatNeverStartsSavesNoConversation() async throws {
    let p = parts(readiness: .microphoneDenied)
    p.store.start()
    await waitUntilPaused(p.store)
    p.store.send(.askEnd)
    await p.store.settle()
    #expect(p.store.phase == .none)
    #expect(try await p.history.conversations().isEmpty)
  }

  @Test func aConversationWithNothingSaidSavesNothingWhenEnded() async throws {
    let p = parts()
    p.store.start()
    p.store.send(.askEnd)
    await p.store.settle()
    #expect(try await p.history.conversations().isEmpty)
  }

  @Test func aConversationIsSavedOnceSomethingIsSaid() async throws {
    let p = parts()
    p.store.start()
    p.store.quickReply("Yes.", kind: .answer)
    p.store.quickReply("No.", kind: .answer)
    await p.store.settle()
    #expect(try await p.history.conversations().count == 1)
    p.store.send(.askEnd)
    p.store.confirmEnd()
    await p.store.settle()
    let saved = try await p.history.conversations()
    #expect(saved.count == 1)
    #expect(saved.first?.endedAt != nil)
  }

  // MARK: One-tap answers

  @Test(
    arguments: [
      ("Yes.", QuickReplyKind.answer), ("No.", .answer), ("I don't know.", .answer),
      ("I need a moment.", .aside), ("Can you say that another way?", .aside),
    ])
  func aOneTapAnswerIsSpokenWithoutAModelOrMicrophone(text: String, kind: QuickReplyKind)
    async
  {
    let p = parts(readiness: .microphoneDenied)
    p.store.quickReply(text, kind: kind)
    await p.store.settle()
    let spoken = await p.tts.events.compactMap {
      if case .speak(let utterance) = $0 { utterance.text } else { nil }
    }
    #expect(spoken == [text])
  }
}
