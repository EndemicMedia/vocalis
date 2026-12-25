import SwiftUI
import VocalisConversation
import VocalisDesignSystem

/// "What was said": one order, the order in which it was said.
extension TalkScreen {
  var saidZone: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) {
          saidTitle
          Spacer(minLength: VocalisSpacing.s)
          speakingMark
        }
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          saidTitle
          speakingMark
        }
      }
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
      if isCheckingLines {
        text(
          strings("Tap a line to say who said it.", "Toque em uma frase para dizer quem falou."),
          .callout, .textSecondary)
      }
      // One wrapping row: stacked, these push the answer off the screen.
      VocalisFlowLayout(spacing: VocalisSpacing.xs) {
        if store.lines.contains(where: \.isHeard) { checkLineButton }
        if store.isConversationRunning { partnerButtons }
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(.panel, in: RoundedRectangle(cornerRadius: VocalisRadius.card))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.stream)
  }

  /// What the other person can be told, and the way to forget their words.
  var partnerDataButtons: some View {
    VocalisFlowLayout(spacing: VocalisSpacing.xs) { partnerButtons }
  }

  @ViewBuilder
  private var partnerButtons: some View {
    button(
      strings("Say that I am using this", "Avisar que estou usando isto"), "megaphone",
      kind: .text, id: "talk-spoken-notice"
    ) { store.quickReply(strings.spokenNotice, kind: .aside) }
    if !store.lines.isEmpty {
      button(
        strings("Clear what was said", "Apagar o que foi dito"), "trash", kind: .text,
        id: TalkAccessibilityID.clear
      ) { store.clearWhatWasSaid() }
    }
  }

  private var saidTitle: some View {
    text(strings("What was said", "O que foi dito"), .headline)
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier(TalkAccessibilityID.saidTitle)
      .accessibilityFocused($focus, equals: .title(.said))
  }

  /// Someone is speaking, or it is quiet: from the sound level only.
  @ViewBuilder
  var speakingMark: some View {
    if let isSpeaking = store.speakingNow {
      HStack(spacing: VocalisSpacing.xxs) {
        Image(systemName: isSpeaking ? "waveform" : "minus").accessibilityHidden(true)
        text(
          isSpeaking
            ? strings("Speaking now", "Alguém está falando") : strings("Quiet", "Silêncio"),
          .callout, .textSecondary)
      }
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("talk-speaking-now")
    }
  }

  private var checkLineButton: some View {
    button(
      isCheckingLines
        ? strings("Done checking", "Terminar de conferir")
        : strings("Check a line", "Conferir uma frase"),
      "person.fill.questionmark", kind: .text, id: "talk-check-line"
    ) {
      isCheckingLines.toggle()
      checkedLine = nil
    }
  }

  @ViewBuilder
  private func corrections(_ line: TalkLine) -> some View {
    if line.speaker == .them || line.speaker == .probablyYou {
      button(strings("That was me", "Fui eu"), "person", id: "talk-that-was-me") {
        correct(line, isMe: true)
      }
    }
    if line.speaker != .them {
      button(strings("That was them", "Foi a outra pessoa"), "person.2", id: "talk-that-was-them") {
        correct(line, isMe: false)
      }
    }
  }

  private func correct(_ line: TalkLine, isMe: Bool) {
    checkedLine = nil
    store.correctSpeaker(of: line.id, isMe: isMe)
  }

  /// While checking, a heard line is a button; VoiceOver has the actions always.
  @ViewBuilder
  private func said(_ line: TalkLine) -> some View {
    if isCheckingLines && line.isHeard {
      Button {
        checkedLine = checkedLine == line.id ? nil : line.id
      } label: {
        lineText(line).frame(minHeight: 44)
      }
      .buttonStyle(.plain)
      if checkedLine == line.id {
        VocalisFlowLayout(spacing: VocalisSpacing.xs) {
          corrections(line)
          button(
            store.copiedID == "line" ? strings("Copied", "Copiado") : strings("Copy", "Copiar"),
            store.copiedID == "line" ? "checkmark" : "doc.on.doc", id: "talk-line-copy"
          ) { copy(line.text, id: "line") }
        }
      }
    } else {
      lineText(line).accessibilityActions {
        if line.isHeard { corrections(line) }
      }
    }
  }

  /// A line that is the open question is on screen once, in the box, unless the
  /// user is checking who said what.
  @ViewBuilder
  private func lineText(_ line: TalkLine) -> some View {
    let isOpenQuestion =
      line.speaker == .them && store.session.questions.contains { $0.text == line.text }
    if !isOpenQuestion || isCheckingLines {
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

  func speakerName(_ speaker: TalkLine.Speaker) -> String {
    switch speaker {
    case .them: strings("They", "Outra pessoa")
    case .spokenByVocalis: strings("You, spoken by Vocalis", "Você, na voz do Vocalis")
    case .you: strings("You", "Você")
    case .probablyYou: strings("Probably you", "Provavelmente você")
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
