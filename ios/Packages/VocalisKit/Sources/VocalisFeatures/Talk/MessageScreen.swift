import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

/// Message mode (`20` section 6.2.10): a message pasted from a chat app, how
/// it sounds, what was asked, and wordings of the user's answer, each with Copy
/// and Share. The microphone is never on here.
struct MessageScreen: View {
  @Bindable var message: MessageStore
  let strings: TalkStrings

  @State private var showsWhy = false
  @FocusState private var isFieldFocused: Bool
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    GeometryReader { proxy in
      let isWide = proxy.size.width >= 900 && !typeSize.isAccessibilitySize
      ScrollView {
        VStack(alignment: .leading, spacing: VocalisSpacing.m) {
          statusZone
          if isWide {
            HStack(alignment: .top, spacing: VocalisSpacing.m) {
              theirMessageZone
              yourAnswerZone
            }
          } else {
            theirMessageZone
            yourAnswerZone
          }
        }
        .vocalisPadding(VocalisSpacing.m)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(stateIdentifier)
      }
      .safeAreaInset(edge: .bottom, spacing: 0) { dock.vocalisPadding(VocalisSpacing.s) }
    }
  }

  private var stateIdentifier: String {
    message.hasMessage ? TalkAccessibilityID.chatMessage : TalkAccessibilityID.chatEmpty
  }

  // MARK: How their message sounds

  private var readings: [Reading] {
    guard let reading = message.reading else { return [] }
    return [
      ReadingValue(rawValue: reading.tone.rawValue).map {
        Reading(kind: .tone, value: $0, isProbable: true)
      },
      ReadingValue(rawValue: reading.style.rawValue).map {
        Reading(kind: .style, value: $0, isProbable: true)
      },
    ].compactMap { $0 }
  }

  private var statusZone: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("How their message sounds", "Como a mensagem soa"), .headline)
        .accessibilityAddTraits(.isHeader)
      text(
        strings("Read from the words. It can be wrong.", "Lido pelas palavras. Pode estar errado."),
        .callout, .textSecondary)
      readingsRow
      text(
        strings("Microphone off. Nothing is sent.", "Microfone desligado. Nada é enviado."),
        .callout)
      if showsWhy, let reason = message.toneReason {
        text(reason, .caption).accessibilityIdentifier(TalkAccessibilityID.chatWhyText)
      }
      controls
    }
    .zone(.panel)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.chatStatus)
  }

  @ViewBuilder
  private var readingsRow: some View {
    if readings.isEmpty {
      text(
        message.hasMessage
          ? strings("Not enough to read.", "Não há o bastante para ler.")
          : strings(
            "Paste a message to see how it sounds.", "Cole uma mensagem para ver como soa."),
        .body, .textSecondary)
    } else {
      let words = CanvasStrings()
      HStack(alignment: .top, spacing: VocalisSpacing.l) {
        ForEach(readings) { reading in
          VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
            text(words.readingLabel(reading), .callout, .textSecondary)
            HStack(spacing: VocalisSpacing.xs) {
              ReadingGlyph(value: reading.value)
              text(words.readingWord(reading.value), .reading)
            }
          }
          .accessibilityElement(children: .combine)
        }
      }
    }
  }

  private var controls: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.xs) { controlButtons }
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) { controlButtons }
    }
  }

  @ViewBuilder
  private var controlButtons: some View {
    if message.reading != nil, message.toneReason != nil {
      button(strings("Why?", "Por quê?"), "questionmark.circle", id: TalkAccessibilityID.chatWhy) {
        showsWhy.toggle()
      }
    }
    if message.hasMessage { pasteControl(next: true) }
    button(
      strings("Close message", "Fechar mensagem"), "xmark", id: TalkAccessibilityID.chatClose
    ) { message.close() }
  }

  // MARK: Their message

  private var theirMessageZone: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("Their message", "A mensagem deles"), .headline)
        .accessibilityAddTraits(.isHeader)
      if let received = message.received {
        text(strings("Not kept.", "Não é guardada."), .callout, .textSecondary)
        text(received, .caption).accessibilityIdentifier(TalkAccessibilityID.chatMessage + "-text")
        questions
      } else {
        text(
          strings(
            "Copy a message in your chat app, then tap Paste.",
            "Copie uma mensagem no seu app de conversa e toque em Colar."),
          .body, .textSecondary)
        pasteControl(next: false)
      }
    }
    .zone(.panel)
    .accessibilityElement(children: .contain)
  }

  @ViewBuilder
  private var questions: some View {
    let asked = message.questions
    if !asked.isEmpty {
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        text(
          asked.count == 1
            ? strings("They asked you one thing", "Perguntaram uma coisa a você")
            : strings(
              "They asked you \(asked.count) things", "Perguntaram \(asked.count) coisas a você"),
          .headline)
        ForEach(Array(asked.enumerated()), id: \.offset) { index, question in
          text("\(index + 1). “\(question)”", .caption)
            .accessibilityIdentifier(TalkAccessibilityID.chatQuestion(index))
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(TalkAccessibilityID.chatQuestions)
    }
  }

  /// The system Paste button reads the clipboard with no alert. UI tests
  /// cannot press it, so a launch key stands in for it.
  @ViewBuilder
  private func pasteControl(next: Bool) -> some View {
    let title =
      next ? strings("Paste next message", "Colar a próxima mensagem") : strings("Paste", "Colar")
    if let standIn = message.pasteStandIn {
      button(title, "doc.on.clipboard", kind: .filled, id: TalkAccessibilityID.chatPaste) {
        message.receive(standIn)
      }
    } else {
      PasteButton(payloadType: String.self) { items in
        let pasted = items.joined(separator: "\n")
        Task { @MainActor in message.receive(pasted) }
      }
      .accessibilityLabel(Text(verbatim: title))
      .accessibilityIdentifier(TalkAccessibilityID.chatPaste)
    }
  }

  // MARK: Your answer

  private var yourAnswerZone: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      text(strings("Your answer", "Sua resposta"), .headline)
        .accessibilityAddTraits(.isHeader)
      if message.wordings.isEmpty {
        text(
          strings(
            "Write your answer in a few words. Vocalis can show other ways to say it.",
            "Escreva sua resposta em poucas palavras. O Vocalis pode mostrar outros jeitos de dizer."
          ),
          .body, .textSecondary
        )
        .accessibilityIdentifier(TalkAccessibilityID.chatComposing)
      } else {
        wordingsList
      }
    }
    .zone(.answer)
    .accessibilityElement(children: .contain)
  }

  private var wordingsList: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      if message.copiedID != nil {
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          text(
            strings(
              "Copied. Now paste it in your chat app.",
              "Copiado. Agora cole no seu app de conversa."),
            .bodyEmphasized)
          text(
            strings(
              "It stays on this iPad. Vocalis sends nothing.",
              "Fica neste iPad. O Vocalis não envia nada."),
            .callout, .textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(TalkAccessibilityID.chatCopied)
      } else {
        text(
          strings(
            "Tap Copy, then paste it in your chat app. Vocalis sends nothing.",
            "Toque em Copiar e cole no seu app de conversa. O Vocalis não envia nada."),
          .body, .textSecondary)
      }
      ForEach(message.wordings) { wording in wordingCard(wording) }
      if message.isWorking {
        ProgressView().accessibilityLabel(Text(verbatim: strings("Working", "Trabalhando")))
      }
      if message.noOtherWays {
        text(
          strings(
            "No other way was found this time. Your own words are still here.",
            "Nenhum outro jeito foi encontrado desta vez. Suas palavras continuam aqui."),
          .callout, .textSecondary
        )
        .accessibilityIdentifier(TalkAccessibilityID.chatNoOtherWays)
      }
    }
  }

  private func wordingCard(_ wording: MessageWording) -> some View {
    let id = TalkAccessibilityID.chatWording(wording.id)
    return VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      text(authorship(wording.author), .callout, .textSecondary)
      if let impression = wording.impression {
        text(impressionText(impression), .callout)
          .accessibilityIdentifier(id + "-impression")
      }
      text(wording.text, .communication).accessibilityIdentifier(id + "-text")
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) { actions(wording, id: id) }
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) { actions(wording, id: id) }
      }
    }
    .zone(.panel)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(id)
  }

  @ViewBuilder
  private func actions(_ wording: MessageWording, id: String) -> some View {
    CopySentenceButton(
      text: wording.text, identifier: id + "-copy", strings: CopySentenceStrings(),
      onCopy: { message.markCopied(wording.id) }
    )
    .buttonStyle(.bordered)
    ShareSentenceButton(
      text: wording.text, identifier: id + "-share", isPortuguese: strings.isPortuguese
    )
    .buttonStyle(.bordered)
    button(strings("Speak", "Falar"), "speaker.wave.2", id: id + "-speak") {
      message.speak(wording)
    }
  }

  private func authorship(_ author: MessageWording.Author) -> String {
    switch author {
    case .you: strings("Your words", "Suas palavras")
    case .vocalis:
      strings("Another way to say it, by Vocalis", "Outro jeito de dizer, pelo Vocalis")
    }
  }

  private func impressionText(_ impression: ReplyImpression) -> String {
    switch impression {
    case .clearPolite: strings("Sounds clear and polite", "Soa claro e educado")
    case .direct: strings("Sounds direct", "Soa direto")
    case .warm: strings("Sounds warm", "Soa caloroso")
    case .short: strings("Sounds short", "Soa curto")
    case .maySoundSharp: strings("May sound sharp", "Pode soar seco")
    }
  }

  // MARK: Dock

  private var dock: some View {
    VStack(spacing: VocalisSpacing.s) {
      if message.wordings.isEmpty { field }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) { dockButtons }
        VStack(spacing: VocalisSpacing.xs) { dockButtons }
      }
    }
    .vocalisPadding(VocalisSpacing.s)
    .frame(maxWidth: .infinity)
    .vocalisSurface(.control, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.dock)
  }

  private var field: some View {
    TextField(
      strings("Write it your way", "Escreva do seu jeito"), text: $message.draft, axis: .vertical
    )
    .vocalisFont(.communication)
    .textFieldStyle(.roundedBorder)
    .lineLimit(1...4)
    .focused($isFieldFocused)
    .accessibilityIdentifier(TalkAccessibilityID.chatField)
  }

  @ViewBuilder
  private var dockButtons: some View {
    if message.wordings.isEmpty {
      button(
        strings("Show other ways", "Ver outros jeitos"), "sparkles", kind: .filled, size: .large,
        id: TalkAccessibilityID.chatShowOtherWays
      ) {
        isFieldFocused = false
        message.showOtherWays()
      }
      .disabled(!message.canShowOtherWays)
    } else {
      button(
        strings("Change your words", "Mudar suas palavras"), "pencil", size: .large,
        id: TalkAccessibilityID.chatChangeWords
      ) { message.changeWords() }
    }
    VocalisButton(
      .stop, size: .large, isStopActive: message.isSpeaking, action: { message.stopVoice() }
    ) {
      TalkLabel(title: strings("Stop voice", "Parar voz"), symbol: "stop.fill")
    }
    .disabled(!message.isSpeaking)
    .accessibilityIdentifier(TalkAccessibilityID.chatStop)
  }

  // MARK: Pieces

  private func button(
    _ title: String, _ symbol: String, kind: VocalisButton<TalkLabel>.Kind = .plain,
    size: VocalisButton<TalkLabel>.Size = .regular, id: String,
    action: @escaping @MainActor () -> Void
  ) -> some View {
    VocalisButton(kind, size: size, action: action) { TalkLabel(title: title, symbol: symbol) }
      .accessibilityIdentifier(id)
  }

  private func text(
    _ value: String, _ font: VocalisTypography = .body, _ color: VocalisColor = .textPrimary
  ) -> some View {
    Text(verbatim: value)
      .vocalisFont(font)
      .foregroundStyle(color.color)
      .fixedSize(horizontal: false, vertical: true)
  }
}

extension View {
  /// A padded rounded zone of the Message screen.
  fileprivate func zone(_ kind: MessageZone) -> some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card)
    return vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background {
        switch kind {
        case .panel: shape.fill(VocalisColor.statusFill.color)
        case .answer: shape.fill(VocalisColor.zoneYou.color)
        }
      }
      .overlay {
        shape.strokeBorder(
          (kind == .answer ? VocalisColor.zoneYouLine : .border).color,
          lineWidth: VocalisBorderWidth.standard
        )
        .allowsHitTesting(false)
      }
  }
}

private enum MessageZone { case panel, answer }
