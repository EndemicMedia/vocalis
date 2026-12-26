import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

/// Panels, the answering-style question, the end of a conversation and Show
/// large. All in place: no sheet, alert or full-screen cover.
extension TalkScreen {
  func panelBox(_ id: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      content()
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(.panel, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { panel = nil }
    .accessibilityIdentifier(id)
  }

  private var closeButton: some View {
    button(strings("Close", "Fechar"), "xmark", kind: .text, id: "panel-close") { panel = nil }
      .keyboardShortcut(.cancelAction)
  }

  // MARK: How you answer

  var answeringStyleQuestion: some View {
    panelBox(TalkAccessibilityID.answerStyleQuestion) {
      text(strings("How do you want to answer?", "Como você quer responder?"), .title)
      button(
        strings("Vocalis speaks for me", "O Vocalis fala por mim"), "speaker.wave.2",
        size: .large, id: TalkAccessibilityID.answerSpeaks
      ) { choose(.vocalisSpeaks) }
      button(
        strings("I say it myself", "Eu mesmo falo"), "person.wave.2", size: .large,
        id: TalkAccessibilityID.answerMyself
      ) { choose(.iSayIt) }
    }
  }

  private func choose(_ style: AnsweringStyle) {
    var settings = store.settings
    settings.answeringStyle = style
    store.apply(settings)
  }

  var howYouAnswerPanel: some View {
    panelBox("talk-how-you-answer") {
      panelTitle(strings("Who says it", "Quem fala"), of: .howYouAnswer)
      radio(
        strings("Vocalis speaks for me", "O Vocalis fala por mim"),
        isOn: store.settings.answeringStyle == .vocalisSpeaks,
        id: TalkAccessibilityID.answerWay(AnsweringStyle.vocalisSpeaks.rawValue)
      ) { choose(.vocalisSpeaks) }
      radio(
        strings("I say it myself", "Eu mesmo falo"),
        isOn: store.settings.answeringStyle == .iSayIt,
        id: TalkAccessibilityID.answerWay(AnsweringStyle.iSayIt.rawValue)
      ) { choose(.iSayIt) }
      radio(
        strings("I can't talk now", "Não consigo falar agora"),
        isOn: store.settings.cannotTalkNow, id: TalkAccessibilityID.cannotTalk
      ) {
        var settings = store.settings
        settings.cannotTalkNow.toggle()
        store.apply(settings)
      }
      if store.settings.cannotTalkNow {
        button(
          strings("Show \"I will type\"", "Mostrar \"Vou digitar\""),
          "arrow.up.left.and.arrow.down.right", id: "talk-show-will-type"
        ) { localLarge = strings.iWillType }
      }
      modeRows
      voiceLevelRows
      closeButton
    }
  }

  /// Rule 3 of `18` section 6.5: how loud the user is, close to the iPad.
  @ViewBuilder
  private var voiceLevelRows: some View {
    if store.canHear && !store.isConversationRunning {
      text(strings("My voice", "Minha voz"), .headline)
      switch store.voiceLevelSample {
      case .listening:
        text(
          strings(
            "Say a sentence as you normally would, then tap Done.",
            "Diga uma frase como de costume e toque em Pronto."))
        button(
          strings("Done", "Pronto"), "checkmark", kind: .filled, id: "talk-voice-level-done"
        ) { store.finishVoiceLevelSample() }
      case .idle, .failed:
        if store.voiceLevelSample == .failed {
          text(
            strings(
              "Vocalis did not hear enough. Try again.", "O Vocalis ouviu pouco. Tente de novo."))
        }
        text(
          store.settings.ownVoiceLevel == nil
            ? strings(
              "Vocalis can mark loud, close lines as probably you.",
              "O Vocalis pode marcar falas altas e próximas como provavelmente suas.")
            : strings("Your voice level is set.", "O nível da sua voz está definido."),
          .callout, .textSecondary)
        button(
          strings("Learn my voice level", "Aprender o nível da minha voz"), "mic",
          id: "talk-voice-level-start"
        ) { store.startVoiceLevelSample() }
        if store.settings.ownVoiceLevel != nil {
          button(
            strings("Forget my voice level", "Esquecer o nível da minha voz"), "trash",
            id: "talk-voice-level-forget"
          ) { store.forgetVoiceLevel() }
        }
      }
    }
  }

  /// Only the modes this build offers. Choose is always one.
  @ViewBuilder
  private var modeRows: some View {
    if store.session.availableModes.count > 1 {
      text(strings("When Vocalis speaks", "Quando o Vocalis fala"), .headline)
      ForEach(ConversationMode.allCases, id: \.self) { mode in
        if isOffered(mode) {
          radio(
            modeTitle(mode), isOn: store.session.mode == mode,
            id: TalkAccessibilityID.modeOption(mode.rawValue)
          ) {
            // The row's sentence is the explanation; the tap turns it on.
            var settings = store.settings
            settings.mode = mode
            if mode != .choose { settings.confirmedModes.insert(mode) }
            store.apply(settings)
          }
        }
      }
    }
  }

  /// Live is turned on in Settings, after its explanation, never from here.
  private func isOffered(_ mode: ConversationMode) -> Bool {
    guard store.session.availableModes.contains(mode) else { return false }
    return mode != .live || store.settings.confirmedModes.contains(.live)
  }

  private func modeTitle(_ mode: ConversationMode) -> String {
    switch mode {
    case .choose:
      return strings(
        "When I tap. Vocalis shows ways to say it. You tap one.",
        "Quando eu toco. O Vocalis mostra jeitos de dizer e você escolhe.")
    case .quick:
      let seconds = Int(store.settings.delay(for: .quick))
      return strings.format(
        "Turn on: After a short wait. Vocalis speaks after %ld seconds, unless you touch the screen.",
        "Ligar: Depois de uma pausa. O Vocalis fala após %ld segundos, se você não tocar na tela.",
        seconds)
    case .live:
      return strings(
        "Turn on: As I talk. Vocalis listens all the time and speaks when you stop.",
        "Ligar: Enquanto eu falo. O Vocalis ouve o tempo todo e fala quando você para.")
    }
  }

  private func radio(
    _ title: String, isOn: Bool, id: String, action: @escaping @MainActor () -> Void
  ) -> some View {
    button(title, isOn ? "largecircle.fill.circle" : "circle", id: id, action: action)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }

  // MARK: Why and phrases

  var whyPanel: some View {
    panelBox(TalkAccessibilityID.why) {
      panelTitle(strings("Why?", "Por quê?"), of: .why)
      if store.settings.shows(.tone), let reason = store.readingReason { text(reason) }
      if let kind = store.tip(isSimple: !showsReadings) {
        text(strings.tip(kind).reason)
        button(
          strings("Not helpful", "Não ajudou"), "hand.thumbsdown", id: "talk-help-not-helpful"
        ) { store.markTipNotHelpful(kind) }
      }
      text(
        strings(
          "Vocalis reads words, not feelings. It can be wrong. It says nothing about you.",
          "O Vocalis lê palavras, não sentimentos. Pode errar. Não diz nada sobre você."))
      closeButton
    }
  }

  var phrasesPanel: some View {
    panelBox("panel-phrases") {
      ScrollView {
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
          VocalisFlowLayout(spacing: VocalisSpacing.xs) { phraseGroupButtons }
          ForEach(shownPhrases) { phrase in
            button(
              phrase.text, "speaker.wave.2", size: .large,
              id: TalkAccessibilityID.phrase(phrase.id)
            ) {
              panel = nil
              store.quickReply(phrase.text, kind: .aside)
            }
          }
          // Always the last rows: shown to the other person, not spoken.
          ForEach(strings.notices, id: \.id) { notice in
            button(notice.label, "arrow.up.left.and.arrow.down.right", id: notice.id) {
              panel = nil
              localLarge = notice.sentence
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .frame(maxHeight: 320)
      .accessibilityFocused($focus, equals: .title(.phrases))
      closeButton
    }
  }

  private var offeredGroups: [ReadyPhraseGroup] {
    ReadyPhraseGroup.allCases.filter { $0 != .favourites || !phrases.isEmpty }
  }

  private var shownGroup: ReadyPhraseGroup {
    if let phraseGroup, offeredGroups.contains(phraseGroup) { return phraseGroup }
    return offeredGroups.first ?? .slowItDown
  }

  private var shownPhrases: [TalkPhrase] {
    Self.phrases(in: shownGroup, favourites: phrases, strings: strings)
  }

  /// Every favourite can be said: the list scrolls.
  static func phrases(
    in group: ReadyPhraseGroup, favourites: [TalkPhrase], strings: TalkStrings
  ) -> [TalkPhrase] {
    group == .favourites ? favourites : strings.readyPhrases(group)
  }

  private var phraseGroupButtons: some View {
    ForEach(offeredGroups, id: \.self) { group in
      button(
        strings.title(group), group == shownGroup ? "largecircle.fill.circle" : "circle",
        id: "talk-ready-group-\(group.rawValue)"
      ) { phraseGroup = group }
      .accessibilityAddTraits(group == shownGroup ? .isSelected : [])
    }
  }

  // MARK: End

  var endAsk: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("End this conversation?", "Encerrar esta conversa?"), .title)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($focus, equals: .endAsk)
        .onAppear { focus = .endAsk }
      text(
        strings(
          "What they said is deleted. Your sentences and a short summary are saved, unless History is off. To stop and read, use Pause.",
          "O que os outros disseram é apagado. Suas frases e um resumo ficam salvos, se o Histórico estiver ligado. Para parar e ler, use Pausar."
        ))
      HStack(spacing: VocalisSpacing.s) {
        button(
          strings("End conversation", "Encerrar conversa"), "xmark", kind: .filled,
          id: TalkAccessibilityID.endConfirm
        ) { store.confirmEnd() }
        button(
          strings("Go back", "Voltar"), "arrow.uturn.backward", id: TalkAccessibilityID.endBack
        ) { store.send(.goBack) }
        .keyboardShortcut(.cancelAction)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.endAsk)
  }

  var ended: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("The conversation ended.", "A conversa terminou."), .title)
      text(
        store.settings.isHistoryEnabled
          ? strings("Your sentences are in History.", "Suas frases estão no Histórico.")
          : strings("History is off. Nothing was kept.", "O Histórico está desligado."))
      button(
        strings("Done", "Pronto"), "checkmark", kind: .filled, id: "talk-ended-done"
      ) { store.send(.finish) }
      button(
        strings("Start another", "Começar outra"), "ear", id: TalkAccessibilityID.start
      ) { store.start() }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.ended)
  }

  // MARK: Show large

  var largeText: String? {
    if case .showingLarge(let sentence, _) = store.session.answer { return sentence }
    return localLarge
  }

  func largeStage(_ sentence: String) -> some View {
    let fromSession: Bool
    if case .showingLarge = store.session.answer { fromSession = true } else { fromSession = false }
    return VStack(spacing: VocalisSpacing.l) {
      // The status is covered, so the listening indicator comes with the stage.
      if let notice = store.listeningNotice(talkStrings: strings) {
        ListeningCapsule(notice: notice)
      }
      ScrollView {
        VStack(spacing: VocalisSpacing.l) {
          Text(verbatim: sentence)
            .vocalisFont(.display)
            .foregroundStyle(VocalisColor.textPrimary.color)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier(TalkAccessibilityID.largeText)
            .accessibilityFocused($focus, equals: .large)
            .onAppear { focus = .large }
          // At large text the buttons would leave no room for the sentence.
          if typeSize.isAccessibilitySize { largeButtonRow(sentence, fromSession: fromSession) }
        }
      }
      if !typeSize.isAccessibilitySize { largeButtonRow(sentence, fromSession: fromSession) }
    }
    .vocalisPadding(VocalisSpacing.xl)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(VocalisColor.background.color)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { closeLarge() }
    .accessibilityIdentifier(TalkAccessibilityID.largeStage)
  }

  /// The sentence on the far half, repeated for the user with what can be done with it.
  func shownCard(_ sentence: String) -> some View {
    let fromSession: Bool
    if case .showingLarge = store.session.answer { fromSession = true } else { fromSession = false }
    return VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      LargeSentence(sentence)
        .accessibilityIdentifier(TalkAccessibilityID.largeText)
      // The dock below already has Stop voice.
      largeButtonRow(sentence, fromSession: fromSession, showsStop: false)
    }
  }

  private func largeButtonRow(
    _ sentence: String, fromSession: Bool, showsStop: Bool = true
  ) -> some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.s) {
        largeButtons(sentence, fromSession: fromSession, showsStop: showsStop)
      }
      VStack(spacing: VocalisSpacing.xs) {
        largeButtons(sentence, fromSession: fromSession, showsStop: showsStop)
      }
    }
  }

  @ViewBuilder
  private func largeButtons(
    _ sentence: String, fromSession: Bool, showsStop: Bool
  ) -> some View {
    button(strings("Speak", "Falar"), "speaker.wave.2", id: TalkAccessibilityID.largeSpeak) {
      localLarge = nil
      // Aloud on purpose, also for someone who usually says it themselves.
      store.send(.speakAloud(sentence))
    }
    if showsStop {
      VocalisButton(
        .stop, isStopActive: store.session.isVocalisSpeaking,
        action: { store.send(.stopVoice) }
      ) {
        TalkLabel(title: strings("Stop voice", "Parar voz"), symbol: "stop.fill")
      }
      .disabled(!store.session.isVocalisSpeaking)
      .accessibilityIdentifier("large-stop")
    }
    button(
      store.copiedID == "large" ? strings("Copied", "Copiado") : strings("Copy", "Copiar"),
      store.copiedID == "large" ? "checkmark" : "doc.on.doc", id: TalkAccessibilityID.largeCopy
    ) { copy(sentence, id: "large") }
    if fromSession && store.settings.primaryReplyAction == .showLarge {
      button(
        strings("I said it", "Já falei"), "checkmark", kind: .filled,
        id: TalkAccessibilityID.largeSaidIt
      ) { store.iSaidIt() }
    }
    button(strings("Close", "Fechar"), "xmark", id: TalkAccessibilityID.largeClose) {
      closeLarge()
    }
    .keyboardShortcut(.cancelAction)
  }

  private func closeLarge() {
    localLarge = nil
    store.send(.closeLarge)
  }
}
