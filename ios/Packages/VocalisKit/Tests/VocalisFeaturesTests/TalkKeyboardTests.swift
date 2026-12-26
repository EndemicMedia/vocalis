import Foundation
import SwiftUI
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisConversation
@testable import VocalisFeatures

/// The keyboard table of `20` section 9.3, focus and the voice button.
@MainActor
@Suite("Talk keyboard and focus")
struct TalkKeyboardTests {
  private func handler(_ store: TalkStore, copied: @escaping @MainActor (String) -> Void = { _ in })
    -> TalkShortcutHandler
  {
    TalkShortcutHandler(
      store: store, strings: TalkStrings(localeIdentifier: "en"),
      copy: { sentence, _ in copied(sentence) }, focusField: { store.isTyping = true })
  }

  private func store() -> TalkStore {
    TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(rewrites: ["Could I have some water?"]),
        tts: FakeTTSService(), speechInput: FakeSpeechInput(), sleep: { _ in }))
  }

  @Test func noTwoShortcutsShareKeys() {
    let talk = TalkShortcut.allCases.map { "\($0.modifiers.rawValue) \($0.key.character)" }
    let places = CanvasShortcut.allCases.map { "\(EventModifiers.command.rawValue) \($0.key)" }
    #expect(Set(talk + places).count == talk.count + places.count)
  }

  @Test func commandReturnSpeaksTheFilledWordingAndControlOneTheFirst() async {
    let store = store()
    store.draft = "water"
    store.showOtherWays()
    await store.settle()
    var copied: [String] = []
    handler(store) { copied.append($0) }.perform(.copyFilled)
    #expect(copied == ["Could I have some water?"])
    handler(store).perform(.choice(1))
    await store.settle()
    #expect(store.lastSpoken == "water")
  }

  @Test func overAMessageOnlyStopVoiceActs() async {
    let store = store()
    store.draft = "water"
    store.showOtherWays()
    await store.settle()
    store.message.open()
    for shortcut in TalkShortcut.allCases { handler(store).perform(shortcut) }
    await store.settle()
    #expect(store.lastSpoken == nil)
    #expect(!store.isTyping)
    #expect(store.session.answer != .capturing)
    #expect(!store.message.isSpeaking)
  }

  @Test func typeAndPause() {
    let store = store()
    handler(store).perform(.type)
    #expect(store.isTyping)
    handler(store).perform(.pause)
    #expect(store.phase != .paused)
    store.start()
    handler(store).perform(.pause)
    #expect(store.phase == .paused)
    handler(store).perform(.pause)
    #expect(store.phase == .listening)
  }

  @Test func focusGoesToTheTitleAndBackToTheOpener() {
    #expect(TalkFocusTarget.after(nil, .view) == .title(.view))
    #expect(TalkFocusTarget.after(.view, .why) == .title(.why))
    #expect(TalkFocusTarget.after(.view, nil) == .opener(.view))
    #expect(TalkFocusTarget.after(nil, nil) == nil)
  }

  @Test func aTapStartsAndEndsAndHoldingIsNeverNeeded() {
    #expect(AnswerByVoiceControl.tap(isCapturing: false) == .answerByVoice)
    #expect(AnswerByVoiceControl.tap(isCapturing: true) == .turnClosed)
    #expect(AnswerByVoiceControl.longPress(isCapturing: false) == .answerByVoice)
    #expect(AnswerByVoiceControl.longPress(isCapturing: true) == nil)
    #expect(ConversationSettings().voiceInputGesture == .tap)
  }
}
