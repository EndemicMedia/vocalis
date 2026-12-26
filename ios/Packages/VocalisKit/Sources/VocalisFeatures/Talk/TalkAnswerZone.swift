import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

#if canImport(UIKit)
  import UIKit
#endif

/// "Your answer": one moment at a time.
extension TalkScreen {
  var answerZone: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card)
    // Tighter than the other zones: the answers have to end above the dock.
    return VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      if !picksInFocus { answerTitle }
      switch store.phase {
      case .askingEnd: endAsk.id(TalkAccessibilityID.endConfirm)
      case .ended: ended
      default:
        messages
        cancelledRequest
        // Only Face to face reaches this: elsewhere the stage covers the zone.
        if let large = largeText { shownCard(large) } else { momentContent }
      }
    }
    .vocalisPadding(picksInFocus ? VocalisSpacing.s : VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(VocalisColor.zoneYou.color, in: shape)
    .overlay {
      shape.strokeBorder(VocalisColor.zoneYouLine.color, lineWidth: VocalisBorderWidth.standard)
        .allowsHitTesting(false)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.answerZone)
  }

  private var answerTitle: some View {
    text(strings("Your answer", "Sua resposta"), .headline)
      .accessibilityAddTraits(.isHeader)
  }

  /// The large line says what is happening; the second what a tap does.
  private func heading(_ large: String, _ second: String, id: String) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
      text(large, isFocus ? .callout : .title)
        .accessibilityIdentifier(TalkAccessibilityID.answerNow)
      text(second, isFocus ? .callout : .body, .textSecondary)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(id)
  }

  private var saysItThemselves: Bool { store.settings.primaryReplyAction == .showLarge }

  /// A cancelled request keeps the words and can be tried again.
  @ViewBuilder
  private var cancelledRequest: some View {
    if let words = store.cancelledWords {
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        text(strings("Your words", "Suas palavras"), .headline, .textSecondary)
        text(words, .communication)
          .accessibilityIdentifier(ExpansionAccessibilityID.fragment)
        button(
          strings("Try again", "Tentar de novo"), "arrow.clockwise",
          id: ExpansionAccessibilityID.retry
        ) { store.retry() }
      }
    }
  }

  /// The explanation before the system asks, and what still works without
  /// the microphone.
  func speechProblemCard(_ problem: SpeechReadiness) -> some View {
    let message: String
    let id: String
    switch problem {
    case .needsPermission:
      message = strings(
        "Vocalis needs the microphone and speech recognition to hear. Sound stays on this iPad and is not kept.",
        "O Vocalis precisa do microfone e do reconhecimento de fala para ouvir. O som fica neste iPad e não é guardado."
      )
      id = TalkAccessibilityID.permissionAsk
    case .microphoneDenied, .recognitionDenied:
      message = strings(
        "Vocalis may not use the microphone or speech recognition. You can allow it in iPad Settings, or type.",
        "O Vocalis não pode usar o microfone ou o reconhecimento de fala. Você pode permitir nos Ajustes do iPad, ou digitar."
      )
      id = TalkAccessibilityID.permissionDenied
    case .ready, .languageUnsupported, .recognizerUnavailable:
      message = strings(
        "This iPad cannot recognize speech in this language right now. You can still type and speak.",
        "Este iPad não reconhece fala neste idioma agora. Você ainda pode digitar e falar.")
      id = TalkAccessibilityID.recognizerMissing
    }
    return VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(message)
      HStack(spacing: VocalisSpacing.s) {
        if problem == .needsPermission {
          button(
            strings("Continue", "Continuar"), "mic", kind: .filled,
            id: TalkAccessibilityID.permissionContinue
          ) { store.allowSpeech() }
        }
        #if canImport(UIKit)
          if problem == .microphoneDenied || problem == .recognitionDenied {
            button(
              strings("Open iPad Settings", "Abrir Ajustes do iPad"), "gearshape", kind: .filled,
              id: TalkAccessibilityID.permissionSettings
            ) {
              if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
          }
        #endif
        button(
          strings("Type instead", "Digitar"), "keyboard", id: TalkAccessibilityID.permissionType
        ) {
          store.isTyping = true
          store.dismissSpeechProblem()
        }
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(.panel, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(id)
  }

  @ViewBuilder
  private var momentContent: some View {
    switch store.moment {
    case .listen: listenMoment
    case .theyAsk: theyAskMoment
    case .hearing: hearingMoment
    case .composing: composingMoment
    case .pick: pickMoment
    case .speaking: speakingMoment
    case .after: afterMoment
    case .nothingHeard: nothingHeardMoment
    }
  }

  @ViewBuilder
  private var listenMoment: some View {
    if store.phase == .paused {
      heading(
        strings("Listening is paused.", "A escuta está pausada."),
        strings("You can still answer.", "Você ainda pode responder."),
        id: TalkAccessibilityID.paused)
    } else if store.isConversationRunning {
      helpLine
      heading(
        strings("Nothing to answer right now.", "Nada para responder agora."),
        store.canHear
          ? strings(
            "You can just listen. To say something, tap Answer by voice or Type.",
            "Você pode só ouvir. Para dizer algo, toque em Responder falando ou em Digitar.")
          : strings("To say something, tap Type.", "Para dizer algo, toque em Digitar."),
        id: TalkAccessibilityID.listen)
    } else {
      idleMoment
    }
  }

  @ViewBuilder
  private var idleMoment: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      text(strings("What do you need?", "Do que você precisa?"), .title)
        .accessibilityIdentifier(TalkAccessibilityID.answerNow)
      text(
        strings(
          "Type and Vocalis says it, or say a phrase.",
          "Digite e o Vocalis fala, ou use uma frase pronta."),
        .body, .textSecondary
      )
      .accessibilityIdentifier(ExpansionAccessibilityID.emptyPrompt)
      if store.canHear {
        // Short at large text: the long sentence ended half under the Stop bar.
        text(
          typeSize.isAccessibilitySize
            ? strings("The mic is off until you ask.", "Microfone desligado até você pedir.")
            : strings(
              "The microphone turns on only when you start a conversation or tap Answer by voice.",
              "O microfone só liga quando você começa uma conversa ou toca em Responder falando."),
          .callout, .textSecondary)
        button(
          strings("Start a conversation", "Começar uma conversa"), "ear", kind: .filled,
          size: .large, id: TalkAccessibilityID.start
        ) { store.start() }
      }
      button(
        strings("Answer a message", "Responder a uma mensagem"), "text.bubble",
        size: .large, id: TalkAccessibilityID.chatOpen
      ) { store.message.open() }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.idle)
  }

  /// At most one line and one button.
  @ViewBuilder
  private var helpLine: some View {
    if let kind = store.tip(isSimple: !showsReadings) {
      let tip = strings.tip(kind)
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        text(tip.line, .bodyEmphasized)
        VocalisFlowLayout(spacing: VocalisSpacing.xs) {
          button(tip.action, "tortoise", id: TalkAccessibilityID.helpAction) {
            phraseGroup = tip.group
            panel = .phrases
          }
          // The status offers "Why?" only with readings, which a tip can lack.
          button(
            strings("Why this tip?", "Por que esta dica?"), "questionmark.circle", kind: .text,
            id: "talk-help-why"
          ) { toggle(.why) }
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(TalkAccessibilityID.help)
    }
  }

  @ViewBuilder
  private var theyAskMoment: some View {
    helpLine
    heading(
      strings("They asked you a question.", "Fizeram uma pergunta a você."),
      saysItThemselves
        ? strings(
          "Tap Show large on one, and read it out. Vocalis stays silent.",
          "Toque em uma resposta para ver grande e leia em voz alta. O Vocalis fica em silêncio.")
        : strings(
          "Take your time. Tap an answer and Vocalis says it out loud.",
          "Sem pressa. Toque em uma resposta e o Vocalis fala em voz alta."),
      id: TalkAccessibilityID.yourTurn)
    readyAnswers
    text(
      saysItThemselves
        ? strings("Or use your own words: Type, below.", "Ou use suas palavras: Digitar, abaixo.")
        : strings("Or use your own words, below.", "Ou use suas palavras, abaixo."),
      .callout, .textSecondary)
  }

  private var readyAnswers: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      text(strings("Ready-made answers", "Respostas prontas"), .headline, .textSecondary)
      if isFocus || !typeSize.isAccessibilitySize {
        // One row where it fits, so the answers end above the dock. Not a lazy grid,
        // which leaves the ones off screen out of the accessibility tree.
        buttonRow(alwaysStacked: true) { answerButtons }
      } else {
        answerButtons
      }
    }
  }

  @ViewBuilder
  private var answerButtons: some View {
    answer(strings.yes, .answer, TalkAccessibilityID.answerYes)
    answer(strings.no, .answer, TalkAccessibilityID.answerNo)
    answer(strings.dontKnow, .answer, TalkAccessibilityID.answerDontKnow)
    answer(strings.needAMoment, .aside, TalkAccessibilityID.answerMoment)
    answer(strings.sayItAnotherWay, .aside, TalkAccessibilityID.answerSayAgain)
  }

  private func answer(_ sentence: String, _ kind: QuickReplyKind, _ id: String) -> some View {
    button(
      sentence, saysItThemselves ? "arrow.up.left.and.arrow.down.right" : "speaker.wave.2",
      size: .large, id: id
    ) { store.quickReply(sentence, kind: kind) }
  }

  @ViewBuilder
  private var hearingMoment: some View {
    heading(
      strings("Vocalis is hearing you.", "O Vocalis está ouvindo você."),
      strings(
        "The people near you can hear you too. After Done, you pick what Vocalis says.",
        "Quem está perto também ouve. Depois de Pronto, você escolhe o que o Vocalis fala."),
      id: TalkAccessibilityID.capturing)
    if !store.partialWords.isEmpty {
      VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
        text(strings("Your words so far", "Suas palavras até agora"), .callout, .textSecondary)
        text(store.partialWords, .communication)
      }
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier(TalkAccessibilityID.partialWords)
    }
    HStack(spacing: VocalisSpacing.s) {
      button(
        strings("Done", "Pronto"), "checkmark", kind: .filled, size: .large,
        id: TalkAccessibilityID.captureDone
      ) { store.send(.turnClosed) }
      cancelButton
    }
  }

  private var cancelButton: some View {
    button(
      strings("Cancel", "Cancelar"), "xmark", id: ExpansionAccessibilityID.cancel
    ) { store.send(.cancel) }
  }

  @ViewBuilder
  private var composingMoment: some View {
    heading(
      strings("Your words are ready.", "Suas palavras estão prontas."),
      strings(
        "Vocalis is finding another way to say it.",
        "O Vocalis está procurando outro jeito de dizer."),
      id: TalkAccessibilityID.composing)
    if let words = store.currentOwnWords {
      text(words, .communication)
        .accessibilityIdentifier(ExpansionAccessibilityID.fragment)
    }
    ProgressView()
      .accessibilityLabel(Text(verbatim: strings("Working", "Trabalhando")))
      .accessibilityIdentifier(ExpansionAccessibilityID.loading)
    cancelButton
  }

  // MARK: Pick

  @ViewBuilder
  private var pickMoment: some View {
    switch store.session.answer {
    case .countdown(let wordings, let countdown):
      countdownCard(wordings, countdown)
    case .choosing(let wordings):
      choices(wordings)
    default:
      EmptyView()
    }
  }

  private func countdownCard(_ wordings: Wordings, _ countdown: Countdown) -> some View {
    let sentence =
      countdown.speech.choice == .rewrite
      ? wordings.rewrites.first ?? wordings.ownWords : wordings.ownWords
    return VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      TalkCountdownNumber(seconds: countdown.speech.delay, strings: strings)
      text(wordings.ownWords, .body, .textSecondary)
      spokenSentence(sentence)
      button(
        strings("Cancel", "Cancelar"), "xmark", kind: .filled, size: .large,
        id: TalkAccessibilityID.countdownCancel
      ) { store.send(.touched) }
      .keyboardShortcut(.cancelAction)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.countdown)
  }

  @ViewBuilder
  private func choices(_ wordings: Wordings) -> some View {
    let count = store.rewrites.count
    if picksInFocus {
      wordingList(wordings)
      answerTitle
      choiceIntro(wordings)
    } else {
      choiceIntro(wordings)
      wordingList(wordings)
    }
    if store.rewrites.first?.isFromPartialResult == true {
      text(
        strings("Some suggestions could not be read.", "Algumas sugestões não puderam ser lidas."),
        .callout, .textSecondary
      )
      .accessibilityIdentifier(ExpansionAccessibilityID.partialNotice)
    }
    if store.rewrites.first?.isFromPartialResult == true && count == 1 {
      text(
        strings("Only one other way was found.", "Só foi encontrado um outro jeito."),
        .callout, .textSecondary
      )
      .accessibilityIdentifier(ExpansionAccessibilityID.singleCandidateNotice)
    }
    HStack(spacing: VocalisSpacing.s) {
      button(
        strings("Show other ways", "Ver outros jeitos"), "arrow.clockwise",
        id: ExpansionAccessibilityID.regenerate
      ) { store.retry() }
      if count > 0 {
        button(
          strings("Change how it sounds", "Mudar o jeito"), "slider.horizontal.3",
          id: TalkAccessibilityID.moreWays
        ) { showsRewording.toggle() }
      }
    }
    if showsRewording && count > 0 { rewording }
    button(
      strings("Clear answer", "Limpar resposta"), "arrow.uturn.backward", kind: .text,
      id: TalkAccessibilityID.startOver
    ) { store.send(.cancel) }
  }

  @ViewBuilder
  private func choiceIntro(_ wordings: Wordings) -> some View {
    let count = store.rewrites.count
    heading(
      count == 0
        ? strings("Say it like this?", "Dizer assim?")
        : count == 1
          ? strings("Pick one. Both say what you just said.", "Escolha uma. As duas dizem o mesmo.")
          : strings(
            "Pick one. They all say what you just said.", "Escolha uma. Todas dizem o mesmo."),
      saysItThemselves
        ? strings("Tap Show large and read it out.", "Toque em Mostrar grande e leia em voz alta.")
        : strings(
          "Tap Speak on the one you want. Vocalis says it out loud.",
          "Toque em Falar na que você quiser. O Vocalis fala em voz alta."),
      id: TalkAccessibilityID.choosing)
    if !wordings.doubts.isEmpty && !wordings.doubts.contains(.chooseMode) {
      text(
        strings(
          "Vocalis did not speak. Check the words and pick one.",
          "O Vocalis não falou. Confira as palavras e escolha."),
        .bodyEmphasized
      )
      .accessibilityIdentifier(TalkAccessibilityID.notSure)
    }
    if store.isRecognitionWeak {
      text(
        strings(
          "Vocalis is not sure it heard you right.", "O Vocalis não tem certeza do que ouviu."),
        .bodyEmphasized
      )
      .accessibilityIdentifier(TalkAccessibilityID.lowConfidence)
    }
  }

  private func wordingList(_ wordings: Wordings) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      if isFocus {
        focusCards(wordings.ownWords)
      } else {
        ownCard(wordings.ownWords)
        ForEach(Array(store.rewrites.enumerated()), id: \.element.candidate.id) { index, _ in
          wordingCard(index)
        }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(ExpansionAccessibilityID.candidates)
  }

  @ViewBuilder
  func wordingCard(_ index: Int, isLarge: Bool = false) -> some View {
    if editingIndex == index {
      editor(index)
    } else if store.rewrites.indices.contains(index) {
      rewriteCard(index, store.rewrites[index].candidate, isLarge: isLarge)
    }
  }

  private var rewording: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.xs) { rewordButtons }
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) { rewordButtons }
    }
    .disabled(store.isRewording)
  }

  @ViewBuilder
  private var rewordButtons: some View {
    reword(.softer, strings("Softer", "Mais suave"), "leaf")
    reword(.firmer, strings("Firmer", "Mais firme"), "hand.raised")
    reword(.shorter, strings("Shorter", "Mais curta"), "arrow.down.right.and.arrow.up.left")
    reword(.clearer, strings("Clearer", "Mais clara"), "sun.max")
  }

  private func reword(_ kind: TalkRewording, _ title: String, _ symbol: String) -> some View {
    button(title, symbol, id: TalkAccessibilityID.reword(kind.rawValue)) { store.reword(kind) }
  }

  private var primary: SentencePrimary { saysItThemselves ? .showLarge : .speak }

  func ownCard(_ words: String, isLarge: Bool = false) -> some View {
    let id = "own"
    return SentenceCard(
      model: SentenceCardModel(
        id: id, source: .yourWords, text: words, note: note(for: words), isFilled: isLarge,
        isCopied: store.copiedID == id),
      primary: primary,
      more: [alternative(nil, words, prefix: "talk-own-words")],
      identifiers: SentenceCardIdentifiers(
        container: TalkAccessibilityID.ownWords, text: ExpansionAccessibilityID.fragment,
        speak: "talk-own-words-speak", copy: "talk-own-words-copy", more: "talk-own-words-more"),
      isLarge: isLarge,
      onSpeak: { saysItThemselves ? store.showLarge(nil) : store.speakWording(nil) },
      onCopy: { copy(words, id: id) })
  }

  private func rewriteCard(_ index: Int, _ candidate: Candidate, isLarge: Bool) -> some View {
    let id = candidate.id.uuidString
    let prefix = ExpansionAccessibilityID.candidate(id: candidate.id)
    var more = [
      SentenceAction(
        id: ExpansionAccessibilityID.candidateEdit(id: candidate.id),
        title: strings("Edit", "Editar"), symbolName: "pencil"
      ) {
        editDraft = candidate.text
        editFailed = false
        editingIndex = index
        store.send(.touched)
      },
      SentenceAction(
        id: ExpansionAccessibilityID.candidateSave(id: candidate.id),
        title: strings("Save as phrase", "Salvar como frase"), symbolName: "square.grid.2x2"
      ) { store.saveAsPhrase(index) },
    ]
    more.append(alternative(index, candidate.text, prefix: prefix))
    return SentenceCard(
      model: SentenceCardModel(
        id: id, source: candidate.isEdited ? .changedByYou : .anotherWay, text: candidate.text,
        note: note(for: candidate.text),
        isFilled: isFocus ? isLarge : index == 0, isCopied: store.copiedID == id),
      primary: primary,
      more: more,
      identifiers: SentenceCardIdentifiers(
        container: prefix,
        source: ExpansionAccessibilityID.candidateAuthorship(id: candidate.id),
        text: ExpansionAccessibilityID.candidateText(id: candidate.id),
        speak: ExpansionAccessibilityID.candidateSpeak(id: candidate.id),
        copy: prefix + "-copy", more: prefix + "-more"),
      isLarge: isLarge,
      onSpeak: { saysItThemselves ? store.showLarge(index) : store.speakShown(index) },
      onCopy: { copy(candidate.text, id: id) })
  }

  /// How the sentence may land, once known. "Show less" hides it.
  private func note(for sentence: String) -> String? {
    guard showsReadings else { return nil }
    return store.impressions[sentence].map(strings.impression)
  }

  /// The way of answering that is not the card's first button.
  private func alternative(_ index: Int?, _ sentence: String, prefix: String) -> SentenceAction {
    if saysItThemselves {
      SentenceAction(
        id: prefix + "-speak-aloud", title: strings("Speak", "Falar"), symbolName: "speaker.wave.2"
      ) {
        if let index { store.speakShown(index) } else { store.speakWording(nil) }
      }
    } else {
      SentenceAction(
        id: prefix + "-large", title: strings("Show large", "Mostrar grande"),
        symbolName: "arrow.up.left.and.arrow.down.right"
      ) { localLarge = sentence }
    }
  }

  /// Copies; never speaks, never sends.
  func copy(_ sentence: String, id: String) {
    pasteboard.write(sentence)
    store.markCopied(id)
  }

  private func editor(_ index: Int) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      // The sentence being changed stays in view until it is saved.
      if store.rewrites.indices.contains(index) {
        text(store.rewrites[index].candidate.text, .callout, .textSecondary)
          .accessibilityIdentifier(
            ExpansionAccessibilityID.candidateText(id: store.rewrites[index].candidate.id))
      }
      TextField(strings("Your sentence", "Sua frase"), text: $editDraft, axis: .vertical)
        .vocalisFont(.communication)
        .textFieldStyle(.roundedBorder)
        .accessibilityIdentifier(ExpansionAccessibilityID.editorText)
      if editFailed {
        text(
          strings("Write something shorter than 1000 characters.", "Escreva até 1000 caracteres."),
          .callout, .statusError
        )
        .accessibilityIdentifier(ExpansionAccessibilityID.editorError)
      }
      HStack(spacing: VocalisSpacing.s) {
        button(
          strings("Save", "Salvar"), "checkmark", kind: .filled,
          id: ExpansionAccessibilityID.editorSave
        ) {
          if store.edit(index, to: editDraft) { editingIndex = nil } else { editFailed = true }
        }
        button(
          strings("Cancel", "Cancelar"), "xmark", id: ExpansionAccessibilityID.editorCancel
        ) { editingIndex = nil }
        .keyboardShortcut(.cancelAction)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(ExpansionAccessibilityID.editor)
  }

  // MARK: Speaking and after

  @ViewBuilder
  private var speakingMoment: some View {
    let sentence = store.session.aside ?? store.lastSpoken ?? ""
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      heading(
        strings("Vocalis is saying this out loud.", "O Vocalis está falando em voz alta."),
        strings("To stop it, tap Stop voice, below.", "Para parar, toque em Parar voz, abaixo."),
        id: TalkAccessibilityID.speaking)
      text(strings("Speaking", "Falando"), .headline, .textSecondary)
        .accessibilityIdentifier(OutputCardAccessibilityID.status)
      spokenSentence(sentence)
        .accessibilityIdentifier(OutputCardAccessibilityID.text)
      HStack(spacing: VocalisSpacing.s) {
        button(
          strings("Say it again", "Falar de novo"), "arrow.counterclockwise",
          id: OutputCardAccessibilityID.replay
        ) { store.sayAgain(sentence) }
        showLargeButton(sentence)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(OutputCardAccessibilityID.card)
  }

  private func showLargeButton(_ sentence: String) -> some View {
    button(
      strings("Show large", "Mostrar grande"), "arrow.up.left.and.arrow.down.right",
      id: "talk-show-large"
    ) { localLarge = sentence }
  }

  @ViewBuilder
  private var afterMoment: some View {
    if case .said(let sentence) = store.session.answer {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        heading(
          store.speechError != nil
            ? strings("Vocalis could not speak that.", "O Vocalis não conseguiu falar.")
            : strings("Done.", "Pronto."),
          strings(
            "To say more, tap Answer by voice or Type.",
            "Para dizer mais, toque em Responder falando ou em Digitar."),
          id: TalkAccessibilityID.said)
        spokenSentence(sentence)
          .accessibilityIdentifier(OutputCardAccessibilityID.text)
        HStack(spacing: VocalisSpacing.s) {
          button(
            strings("Say it again", "Falar de novo"), "arrow.counterclockwise",
            id: OutputCardAccessibilityID.replay
          ) { store.sayAgain(sentence) }
          showLargeButton(sentence)
          button(
            store.copiedID == "said" ? strings("Copied", "Copiado") : strings("Copy", "Copiar"),
            store.copiedID == "said" ? "checkmark" : "doc.on.doc", id: "talk-said-copy"
          ) { copy(sentence, id: "said") }
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(OutputCardAccessibilityID.card)
    }
  }

  @ViewBuilder
  private var nothingHeardMoment: some View {
    heading(
      strings("Vocalis did not catch that.", "O Vocalis não entendeu."),
      strings(
        "This happens. It says nothing about your voice.",
        "Acontece. Isso não diz nada sobre a sua voz."),
      id: TalkAccessibilityID.nothingHeard)
    HStack(spacing: VocalisSpacing.s) {
      button(
        strings("Try again", "Tentar de novo"), "mic", kind: .filled,
        id: ExpansionAccessibilityID.retry
      ) { store.send(.answerByVoice) }
      button(strings("Type instead", "Digitar"), "keyboard", id: "talk-type-instead") {
        store.isTyping = true
        store.send(.cancel)
      }
    }
    if !store.session.questions.isEmpty { readyAnswers }
  }

  // MARK: Messages

  /// The request finished and only the user's own words are on offer.
  private var isEmptyResult: Bool {
    guard case .choosing = store.session.answer, store.rewrites.isEmpty else { return false }
    return store.compositionError == nil || store.compositionError == .noCandidates
  }

  @ViewBuilder
  private var messages: some View {
    if isEmptyResult {
      text(strings("No other way was found this time.", "Desta vez não há outra versão."))
        .accessibilityIdentifier(ExpansionAccessibilityID.emptyResult)
      retryButton
    }
    if let error = store.compositionError, error != .noCandidates {
      if error == .modelUnavailable {
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
          text(strings("The AI is not available", "A IA não está disponível"), .headline)
          text(
            strings(
              "Vocalis can still speak your words.", "O Vocalis ainda pode falar o que você disse.")
          )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(TalkAccessibilityID.noModel)
      } else if case .inputTooLong = error {
        text(
          strings(
            "This is too long to find other ways. Vocalis can still speak it.",
            "Texto longo demais para outras versões. O Vocalis ainda pode falar.")
        )
        .accessibilityIdentifier(ExpansionAccessibilityID.error)
      } else if error == .guardrailRejected {
        text(
          strings(
            "Vocalis will not suggest another way for this. Your own words are ready to speak.",
            "O Vocalis não vai sugerir outra versão disso. Suas palavras estão prontas para falar.")
        )
        .accessibilityIdentifier(ExpansionAccessibilityID.error)
      } else {
        text(strings("No other way was found this time.", "Desta vez não há outra versão."))
          .accessibilityIdentifier(ExpansionAccessibilityID.error)
        retryButton
      }
    }
    if store.settingsError != nil {
      notice(
        strings("Could not save your choice.", "Não foi possível salvar sua escolha."),
        id: "talk-settings-error", dismissID: "talk-settings-error-dismiss")
    }
    if store.speechError != nil {
      text(
        strings("Vocalis could not speak that.", "O Vocalis não conseguiu falar."), .bodyEmphasized,
        .statusError
      )
      .accessibilityIdentifier(OutputCardAccessibilityID.error)
    }
    if store.didSavePhrase {
      notice(
        strings("Saved to your phrase bank.", "Salvo nas suas frases."),
        id: ExpansionAccessibilityID.saveFeedback,
        dismissID: ExpansionAccessibilityID.saveFeedbackDismiss)
    }
    if store.saveError != nil {
      notice(
        strings("Could not save the phrase.", "Não foi possível salvar a frase."),
        id: ExpansionAccessibilityID.saveError, dismissID: "expansion-save-error-dismiss")
    }
    if store.historyError != nil {
      notice(
        strings("Could not save to history.", "Não foi possível salvar no histórico."),
        id: ExpansionAccessibilityID.historyError,
        dismissID: ExpansionAccessibilityID.historyErrorDismiss)
    }
  }

  private var retryButton: some View {
    button(
      strings("Try again", "Tentar de novo"), "arrow.clockwise", id: ExpansionAccessibilityID.retry
    ) { store.retry() }
  }

  private func notice(_ message: String, id: String, dismissID: String) -> some View {
    HStack(spacing: VocalisSpacing.s) {
      text(message)
        .accessibilityIdentifier(id)
      button(strings("Dismiss", "Fechar"), "xmark", kind: .text, id: dismissID) {
        store.dismissMessages()
      }
    }
  }
}

/// The seconds left, counted down on screen.
struct TalkCountdownNumber: View {
  let seconds: TimeInterval
  let strings: TalkStrings
  @State private var start = Date()

  var body: some View {
    TimelineView(.periodic(from: start, by: 1)) { context in
      let left = max(0, Int((seconds - context.date.timeIntervalSince(start)).rounded(.up)))
      Text(
        verbatim: strings.format(
          "Vocalis will say this in %ld seconds.", "O Vocalis vai falar em %ld segundos.", left)
      )
      .vocalisFont(.title)
      .fixedSize(horizontal: false, vertical: true)
    }
  }
}
