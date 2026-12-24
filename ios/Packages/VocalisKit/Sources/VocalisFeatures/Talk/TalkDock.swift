import SwiftUI
import VocalisDesignSystem

/// The dock: the same actions in every moment, with Stop voice always there.
extension TalkScreen {
  var dock: some View {
    VStack(spacing: VocalisSpacing.s) {
      if store.isTyping { field }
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
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      TextField(
        strings("Write it your way", "Escreva do seu jeito"), text: $store.draft, axis: .vertical
      )
      .vocalisFont(.communication)
      .textFieldStyle(.roundedBorder)
      .lineLimit(1...4)
      .focused($isFieldFocused)
      .accessibilityIdentifier(ExpansionAccessibilityID.input)
      HStack(spacing: VocalisSpacing.s) {
        button(
          strings("Show other ways", "Ver outros jeitos"), "sparkles", kind: .filled,
          id: ExpansionAccessibilityID.submit
        ) {
          isFieldFocused = false
          store.showOtherWays()
        }
        .disabled(!store.canSubmit)
        button(
          strings("Speak as typed", "Falar como escrevi"), "speaker.wave.2",
          id: ExpansionAccessibilityID.fallbackSpeak
        ) {
          isFieldFocused = false
          store.speakDraft()
        }
        .disabled(!store.canSpeakDraft)
      }
    }
  }

  @ViewBuilder
  private var dockButtons: some View {
    button(
      strings("Say a phrase", "Frases prontas"), "square.grid.2x2", size: .large,
      id: TalkAccessibilityID.ready
    ) { toggle(.phrases) }
    button(
      strings("I need a moment", "Preciso de um momento"), "hourglass", size: .large,
      id: TalkAccessibilityID.moment
    ) { store.quickReply(strings.needAMoment, kind: .aside) }
    button(
      strings("Type", "Digitar"), "keyboard", size: .large, id: TalkAccessibilityID.type
    ) { store.isTyping.toggle() }
    if store.canHear && !store.settings.cannotTalkNow {
      button(
        strings("Answer by voice", "Responder falando"),
        store.moment == .hearing ? "waveform" : "mic", size: .large, id: TalkAccessibilityID.talk
      ) { store.send(.answerByVoice) }
      .accessibilityAddTraits(store.moment == .hearing ? .isSelected : [])
    }
    VocalisButton(
      .stop, size: .large, isStopActive: store.session.isVocalisSpeaking,
      action: { store.send(.stopVoice) }
    ) {
      TalkLabel(title: strings("Stop voice", "Parar voz"), symbol: "stop.fill")
    }
    .disabled(!store.session.isVocalisSpeaking)
    .accessibilityIdentifier(OutputCardAccessibilityID.stop)
  }
}
