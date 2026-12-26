import SwiftUI
import VocalisContracts
import VocalisConversation

/// The Talk rows of the keyboard table (`20` section 9.3). Command-1 to 4 and
/// Command-U are ``CanvasShortcut``; Escape is `.cancelAction` on each Close.
public enum TalkShortcut: Hashable, CaseIterable, Sendable {
  case answerByVoice, stopVoice, speakFilled, copyFilled, type, pause
  /// The wordings, or the ready-made answers, in order; 1 to 4.
  case choice(Int)

  public static let allCases: [TalkShortcut] =
    [.answerByVoice, .stopVoice, .speakFilled]
    + (1...4).map(TalkShortcut.choice)
    + [.copyFilled, .type, .pause]

  var key: KeyEquivalent {
    switch self {
    case .answerByVoice: "l"
    case .stopVoice: "."
    case .speakFilled: .return
    case .copyFilled: "c"
    case .type: "k"
    case .pause: "p"
    case .choice(let number): KeyEquivalent(Character("\(number)"))
    }
  }

  var modifiers: EventModifiers {
    switch self {
    case .choice: .control
    case .copyFilled: [.shift, .command]
    case .answerByVoice, .stopVoice, .speakFilled, .type, .pause: .command
    }
  }

  func title(_ strings: TalkStrings) -> String {
    switch self {
    case .answerByVoice: strings("Answer by voice", "Responder falando")
    case .stopVoice: strings("Stop voice", "Parar voz")
    case .speakFilled: strings("Speak", "Falar")
    case .copyFilled: strings("Copy", "Copiar")
    case .type: strings("Type", "Digitar")
    case .pause: strings("Pause or resume listening", "Pausar ou retomar a escuta")
    case .choice(let number): strings.format("Answer %ld", "Resposta %ld", number)
    }
  }
}

/// What the keyboard does in Talk. The view gives it what only the view knows.
@MainActor
struct TalkShortcutHandler {
  let store: TalkStore
  let strings: TalkStrings
  var isFocusView = false
  var showsOwnLarge = false
  let copy: @MainActor (_ sentence: String, _ id: String) -> Void
  let focusField: @MainActor () -> Void

  func perform(_ shortcut: TalkShortcut) {
    // A message covers Talk: nothing hidden may speak or listen.
    if store.message.isOpen {
      if shortcut == .stopVoice { store.message.stopVoice() }
      return
    }
    // Any key stops a countdown.
    if case .countdown = store.session.answer {
      store.send(.touched)
      if shortcut == .stopVoice { return }
    }
    switch shortcut {
    case .answerByVoice: answerByVoice()
    case .stopVoice: store.send(.stopVoice)
    case .speakFilled: speakFilled()
    case .copyFilled: copyFilled()
    case .type: focusField()
    case .pause: togglePause()
    case .choice(let number): choose(number - 1)
    }
  }

  private func answerByVoice() {
    guard store.canHear, !store.settings.cannotTalkNow else { return }
    store.send(AnswerByVoiceControl.tap(isCapturing: store.session.answer == .capturing))
  }

  private func togglePause() {
    guard store.isConversationRunning else { return }
    store.send(store.phase == .paused ? .resume : .pause)
  }

  /// The wordings on screen in their order: `nil` is the user's own words.
  private var wordings: [Int?] {
    guard case .choosing = store.session.answer else { return [] }
    guard isFocusView else { return [nil] + store.rewrites.indices.map { $0 } }
    let focus = FocusWordings(rewriteCount: store.rewrites.count, showsOwn: showsOwnLarge)
    return [focus.large] + focus.others
  }

  /// The wording with the filled button.
  private var filled: Int? {
    if isFocusView {
      return FocusWordings(rewriteCount: store.rewrites.count, showsOwn: showsOwnLarge).large
    }
    return store.rewrites.isEmpty ? nil : 0
  }

  private func sentence(_ index: Int?) -> String? {
    index.map { store.wordingText($0) } ?? store.currentOwnWords
  }

  private func speakFilled() {
    if store.isTyping, store.canSpeakDraft {
      store.speakDraft()
    } else if !wordings.isEmpty {
      speak(filled)
    }
  }

  private func speak(_ index: Int?) {
    let saysItThemselves = store.settings.primaryReplyAction == .showLarge
    if let index {
      if saysItThemselves { store.showLarge(index) } else { store.speakShown(index) }
    } else {
      if saysItThemselves { store.showLarge(nil) } else { store.speakWording(nil) }
    }
  }

  private func copyFilled() {
    guard !wordings.isEmpty, let sentence = sentence(filled) else { return }
    let id = filled.flatMap { store.rewrites.indices.contains($0) ? store.rewrites[$0] : nil }
    copy(sentence, id?.candidate.id.uuidString ?? "own")
  }

  /// "Did not catch that" keeps the ready-made answers to an open question.
  private var showsReadyAnswers: Bool {
    store.moment == .theyAsk
      || (store.moment == .nothingHeard && !store.session.questions.isEmpty)
  }

  private func choose(_ position: Int) {
    if showsReadyAnswers {
      let answers: [(String, QuickReplyKind)] = [
        (strings.yes, .answer), (strings.no, .answer), (strings.dontKnow, .answer),
        (strings.needAMoment, .aside),
      ]
      guard answers.indices.contains(position) else { return }
      store.quickReply(answers[position].0, kind: answers[position].1)
    } else if wordings.indices.contains(position) {
      speak(wordings[position])
    }
  }
}

/// What the focused Talk screen lets the menu bar and the keyboard do.
public struct TalkActions {
  let strings: TalkStrings
  let perform: @MainActor (TalkShortcut) -> Void
}

extension FocusedValues {
  @Entry public var vocalisTalkActions: TalkActions? = nil
}

extension TalkScreen {
  var talkActions: TalkActions {
    let handler = TalkShortcutHandler(
      store: store, strings: strings, isFocusView: isFocus, showsOwnLarge: focusShowsOwn,
      copy: copy,
      focusField: {
        store.isTyping = true
        // The field appears first.
        Task { @MainActor in isFieldFocused = true }
      })
    return TalkActions(strings: strings) { handler.perform($0) }
  }
}
