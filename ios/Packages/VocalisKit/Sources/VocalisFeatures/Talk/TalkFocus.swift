import SwiftUI
import VocalisConversation
import VocalisDesignSystem

/// Which wording is very large in Focus and which are below it (`20` section
/// 6.2.15). `nil` is the user's own words; a number is a rewrite.
struct FocusWordings: Equatable {
  let large: Int?
  let others: [Int?]

  /// The large place has the filled button: the first rewrite if there is one,
  /// unless the user swapped their own words into it.
  init(rewriteCount: Int, showsOwn: Bool) {
    let all: [Int?] = [nil] + (0..<rewriteCount).map { $0 }
    let large: Int? = rewriteCount > 0 && !showsOwn ? 0 : nil
    self.large = large
    others = all.filter { $0 != large }
  }
}

/// Focus: the same zones in the same order, compressed.
extension TalkScreen {
  /// The sentence that is about to be, is being, or was spoken.
  @ViewBuilder
  func spokenSentence(_ sentence: String) -> some View {
    if isFocus {
      LargeSentence(sentence)
    } else {
      text(sentence, .communication)
    }
  }

  @ViewBuilder
  func focusCards(_ ownWords: String) -> some View {
    let wordings = FocusWordings(rewriteCount: store.rewrites.count, showsOwn: focusShowsOwn)
    // Two children, or SwiftUI merges the container into the card.
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      focusCard(wordings.large, ownWords, isLarge: true)
      if !store.rewrites.isEmpty {
        button(
          strings("Show the other one", "Mostrar a outra"), "arrow.up.arrow.down",
          id: TalkAccessibilityID.focusSwap
        ) { focusShowsOwn.toggle() }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.focusSentence)
    ForEach(wordings.others, id: \.self) { focusCard($0, ownWords, isLarge: false) }
  }

  @ViewBuilder
  private func focusCard(_ index: Int?, _ ownWords: String, isLarge: Bool) -> some View {
    if let index {
      wordingCard(index, isLarge: isLarge)
    } else {
      ownCard(ownWords, isLarge: isLarge)
    }
  }

  // MARK: What was said

  /// One line, or the whole zone for as long as the user wants it.
  @ViewBuilder
  var focusSaidZone: some View {
    if panel == .said {
      saidZone.accessibilityAction(.escape) { panel = nil }
      button(strings("Close", "Fechar"), "xmark", kind: .text, id: "panel-close") { panel = nil }
        .keyboardShortcut(.cancelAction)
    } else {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) { saidLineParts }
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) { saidLineParts }
      }
      .vocalisPadding(VocalisSpacing.s)
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisSurface(.panel, in: RoundedRectangle(cornerRadius: VocalisRadius.card))
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(TalkAccessibilityID.stream)
      if store.isConversationRunning { partnerDataButtons }
    }
  }

  @ViewBuilder
  private var saidLineParts: some View {
    speakingMark
    let questions = store.session.questions
    if !questions.isEmpty {
      text(
        strings.format(
          "They asked: “%@”", "Perguntaram: “%@”",
          questions.map(\.text).joined(separator: " ")), .callout
      )
      .accessibilityIdentifier(TalkAccessibilityID.asked)
      if !store.session.isVocalisSpeaking {
        button(
          strings("Not for me", "Não é comigo"), "arrow.uturn.backward", kind: .text,
          id: TalkAccessibilityID.notForMe
        ) { store.send(.notForMe) }
      }
    } else if let line = store.lines.last {
      text("\(speakerName(line.speaker)): \(line.text)", .callout)
        .accessibilityIdentifier(TalkAccessibilityID.line(line.id))
    } else {
      text(
        strings("What people say will appear here.", "O que disserem aparece aqui."), .callout,
        .textSecondary)
    }
    button(
      strings("Show what was said", "Mostrar o que foi dito"), "text.bubble",
      id: TalkAccessibilityID.showSaid
    ) { toggle(.said) }
    .accessibilityFocused($focus, equals: .opener(.said))
  }
}
