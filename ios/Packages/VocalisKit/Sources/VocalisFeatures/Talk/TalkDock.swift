import SwiftUI
import VocalisDesignSystem

/// How the dock, the conversation controls and the ready-made answers sit in a
/// window of a given width.
enum TalkButtonRow: Equatable {
  /// Rows that wrap: a narrow window, or accessibility text sizes.
  case wrapping
  /// One row, symbol over name: an iPad held upright.
  case stacked
  /// One row, symbol beside name.
  case sideBySide

  init(width: CGFloat, isAccessibilitySize: Bool) {
    if isAccessibilitySize || width < 660 {
      self = .wrapping
    } else {
      self = width < 900 ? .stacked : .sideBySide
    }
  }
}

extension EnvironmentValues {
  @Entry var stacksTalkLabels = false
}

/// The dock: the same actions in every moment, with Stop voice always there.
extension TalkScreen {
  /// The dock with Stop voice among its buttons.
  var dock: some View { dockCard(includingStop: true) }

  /// The dock for accessibility text sizes, where Stop voice is pinned apart (see ``stopBar``).
  var dockWithoutStop: some View { dockCard(includingStop: false) }

  /// Stop voice on its own, so it stays in reach while the dock scrolls with the content.
  var stopBar: some View {
    HStack { stopButton }
      .vocalisPadding(VocalisSpacing.s)
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisSurface(.card, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
  }

  private func dockCard(includingStop: Bool) -> some View {
    VStack(spacing: VocalisSpacing.s) {
      if store.isTyping { field }
      buttonRow {
        dockActions
        if includingStop { stopButton }
      }
    }
    .vocalisPadding(VocalisSpacing.s)
    .frame(maxWidth: .infinity)
    // Solid, not glass: its buttons carry text, and text over glass failed the contrast audit.
    .vocalisSurface(.card, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.dock)
  }

  /// The same buttons in every shape, so focus stays on one when the window turns.
  ///
  /// - Parameter alwaysStacked: symbol over name in any single row, for long names.
  func buttonRow(
    alwaysStacked: Bool = false, @ViewBuilder content: () -> some View
  ) -> some View {
    let row = TalkButtonRow(
      width: canvasSize.width, isAccessibilitySize: typeSize.isAccessibilitySize)
    let layout =
      row == .wrapping
      ? AnyLayout(VocalisFlowLayout(spacing: VocalisSpacing.xs))
      : AnyLayout(HStackLayout(spacing: VocalisSpacing.xs))
    return layout { content() }
      .environment(
        \.stacksTalkLabels, row == .stacked || (alwaysStacked && row != .wrapping))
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
      .onKeyPress(keys: [.return]) { press in
        guard press.modifiers.isEmpty, store.canSubmit else { return .ignored }
        isFieldFocused = false
        store.showOtherWays()
        return .handled
      }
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
  private var dockActions: some View {
    button(
      strings("Say a phrase", "Frases prontas"), "square.grid.2x2", size: .large,
      id: TalkAccessibilityID.ready
    ) { toggle(.phrases) }
    .accessibilityFocused($focus, equals: .opener(.phrases))
    button(
      strings("I need a moment", "Preciso de um momento"), "hourglass", size: .large,
      id: TalkAccessibilityID.moment
    ) { store.quickReply(strings.needAMoment, kind: .aside) }
    button(
      strings("Type", "Digitar"), "keyboard", size: .large, id: TalkAccessibilityID.type
    ) { store.isTyping.toggle() }
    if store.canHear && !store.settings.cannotTalkNow {
      answerByVoiceButton
    }
  }

  /// A tap starts and a tap ends. With "Hold to talk", a long press also
  /// starts, and letting go ends; the tap keeps working, so holding is never
  /// required.
  private var answerByVoiceButton: some View {
    let holds = store.settings.voiceInputGesture == .hold
    return button(
      strings("Answer by voice", "Responder falando"),
      store.moment == .hearing ? "waveform" : "mic", size: .large, id: TalkAccessibilityID.talk
    ) { store.send(AnswerByVoiceControl.tap(isCapturing: isCapturing)) }
    .simultaneousGesture(
      LongPressGesture(minimumDuration: AnswerByVoiceControl.holdDuration).onEnded { _ in
        if let event = AnswerByVoiceControl.longPress(isCapturing: isCapturing) {
          store.send(event)
        }
      },
      including: holds ? .all : .subviews
    )
    .accessibilityHint(
      holds
        ? strings(
          "Tap to start and tap to end, or hold while you speak.",
          "Toque para começar e terminar, ou segure enquanto fala.")
        : ""
    )
    .accessibilityAddTraits(store.moment == .hearing ? .isSelected : [])
  }

  private var isCapturing: Bool { store.session.answer == .capturing }

  private var stopButton: some View {
    VocalisButton(
      .stop, size: .large, isStopActive: store.session.isVocalisSpeaking,
      action: { store.send(.stopVoice) }
    ) {
      TalkLabel(title: strings("Stop voice", "Parar voz"), symbol: "stop.fill")
        // Stacked, the idle button fails the contrast audit.
        .environment(\.stacksTalkLabels, false)
    }
    .disabled(!store.session.isVocalisSpeaking)
    .accessibilitySortPriority(stopPriority)
    .accessibilityIdentifier(OutputCardAccessibilityID.stop)
  }
}
