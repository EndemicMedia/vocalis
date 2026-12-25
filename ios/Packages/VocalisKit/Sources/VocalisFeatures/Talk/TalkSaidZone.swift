import SwiftUI
import VocalisConversation
import VocalisDesignSystem

/// "What was said": one order, the order in which it was said.
extension TalkScreen {
  var saidZone: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("What was said", "O que foi dito"), .headline)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(TalkAccessibilityID.saidTitle)
      if store.isRecognitionWeak {
        text(
          strings(
            "May be inaccurate. Their words are not kept.",
            "Pode haver erros. As palavras dos outros não são guardadas."),
          .callout, .textSecondary)
      }
      if store.lines.isEmpty {
        text(
          strings("What people say will appear here.", "O que disserem aparece aqui."),
          .body, .textSecondary)
      }
      ForEach(store.lines) { line in
        said(line)
      }
      if !store.session.questions.isEmpty {
        questionBox
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(.panel, in: RoundedRectangle(cornerRadius: VocalisRadius.card))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.stream)
  }

  /// A line that is the open question is on screen once, in the box.
  @ViewBuilder
  private func said(_ line: TalkLine) -> some View {
    let isOpenQuestion =
      line.speaker == .them && store.session.questions.contains { $0.text == line.text }
    if !isOpenQuestion {
      let isMine = line.speaker != .them
      VStack(alignment: isMine ? .trailing : .leading, spacing: VocalisSpacing.xxs) {
        text(speakerName(line.speaker), .callout, isMine ? .textSecondary : .them)
        text(line.text, .caption, isMine ? .primary : .textPrimary)
      }
      .padding(.leading, isMine ? 0 : VocalisSpacing.s)
      .overlay(alignment: .leading) {
        if !isMine {
          VocalisColor.them.color.frame(width: VocalisSpacing.xxs)
        }
      }
      .frame(maxWidth: .infinity, alignment: isMine ? .trailing : .leading)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier(TalkAccessibilityID.line(line.id))
    }
  }

  private func speakerName(_ speaker: TalkLine.Speaker) -> String {
    switch speaker {
    case .them: strings("They", "Outra pessoa")
    case .spokenByVocalis: strings("You, spoken by Vocalis", "Você, na voz do Vocalis")
    case .you: strings("You", "Você")
    }
  }

  private var questionBox: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.status)
    return VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
        text(strings("They asked you", "Perguntaram a você"), .headline, .them)
        ForEach(store.session.questions, id: \.id) { question in
          text(question.text, .caption)
        }
      }
      .accessibilityElement(children: .combine)
      if !store.session.isVocalisSpeaking {
        button(
          strings("Not for me", "Não é comigo"), "arrow.uturn.backward", kind: .text,
          id: TalkAccessibilityID.notForMe
        ) { store.send(.notForMe) }
      }
    }
    .vocalisPadding(VocalisSpacing.s)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(VocalisColor.themSoft.color, in: shape)
    .overlay {
      shape.strokeBorder(VocalisColor.border.color, lineWidth: VocalisBorderWidth.strong)
        .allowsHitTesting(false)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.asked)
  }
}
