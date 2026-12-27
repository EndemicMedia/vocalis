import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The Urgent board (`20-ui-specification.md`, section 6.3): a solid stage of
/// up to six sentences, one tap each. It works with no model and no network.
///
/// The host lays it over the canvas, hides what is below from assistive
/// technology, and removes it from `onClose`. Tapping outside does not close
/// it: a missed tile must not close the board.
public struct UrgentBoardView: View {
  @State private var viewModel: UrgentBoardViewModel
  @State private var isShowingLarge = false
  @AccessibilityFocusState private var isTitleFocused: Bool

  private let strings: UrgentStrings
  private let canvasStrings: CanvasStrings
  private let speakStrings: PhraseSpeakStrings
  private let onChangePhrases: (@MainActor () -> Void)?
  private let onClose: @MainActor () -> Void

  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  #endif

  /// - Parameters:
  ///   - viewModel: Kept for the life of the board.
  ///   - onChangePhrases: Opens the place where urgent phrases are changed;
  ///     `nil` leaves the button out.
  ///   - onClose: Removes the board. Speech is stopped first.
  public init(
    viewModel: UrgentBoardViewModel,
    strings: UrgentStrings = UrgentStrings(),
    canvasStrings: CanvasStrings = CanvasStrings(),
    speakStrings: PhraseSpeakStrings = PhraseSpeakStrings(),
    onChangePhrases: (@MainActor () -> Void)? = nil,
    onClose: @escaping @MainActor () -> Void
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.canvasStrings = canvasStrings
    self.speakStrings = speakStrings
    self.onChangePhrases = onChangePhrases
    self.onClose = onClose
  }

  public var body: some View {
    ZStack {
      board
        .accessibilityHidden(isShowingLarge)
        .disabled(isShowingLarge)
      if isShowingLarge, let phrase = viewModel.lastSpoken {
        ShowLargeView(
          text: phrase.text,
          isSpeaking: viewModel.speaker.isSpeaking,
          strings: strings,
          canvasStrings: canvasStrings,
          onSpeak: { Task { await viewModel.speak(phrase) } },
          onStop: { Task { await viewModel.stop() } },
          onClose: { isShowingLarge = false }
        )
      }
    }
    .task {
      isTitleFocused = true
      await viewModel.load()
    }
  }

  private var board: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.panel, style: .continuous)
    return ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        header
        content
        notices
        footer
      }
      .vocalisPadding(VocalisSpacing.l)
    }
    .vocalisSurface(.panel, in: shape)
    .overlay {
      shape
        .strokeBorder(VocalisColor.statusError.color, lineWidth: 3)
        .allowsHitTesting(false)
    }
    .vocalisPadding(VocalisSpacing.m)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { close() }
    .accessibilityIdentifier(UrgentAccessibilityID.board)
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.m) {
          title
          Spacer(minLength: VocalisSpacing.m)
          headerButtons
        }
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
          title
          headerButtons
        }
      }
      Text(verbatim: strings.subtitle)
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var title: some View {
    Label(canvasStrings.string(CanvasStringKey.urgent), systemImage: "exclamationmark.triangle")
      .vocalisFont(.title)
      .vocalisForeground(.statusError)
      .accessibilityAddTraits(.isHeader)
      .accessibilityFocused($isTitleFocused)
      .accessibilityIdentifier(UrgentAccessibilityID.title)
  }

  private var headerButtons: some View {
    HStack(spacing: VocalisSpacing.xs) {
      // Always there: Stop is never something to look for.
      VocalisButton(
        .stop, size: .large, isStopActive: viewModel.speaker.isSpeaking,
        action: { Task { await viewModel.stop() } }
      ) {
        Label(strings.stop, systemImage: "stop.fill")
      }
      .keyboardShortcut(".", modifiers: .command)
      .accessibilitySortPriority(viewModel.speaker.isSpeaking ? 3 : 0)
      .accessibilityIdentifier(UrgentAccessibilityID.stop)
      VocalisButton(.outline, size: .large, action: close) {
        Label(strings.close, systemImage: "xmark")
      }
      .keyboardShortcut(.cancelAction)
      .accessibilityIdentifier(UrgentAccessibilityID.close)
    }
  }

  @ViewBuilder
  private var content: some View {
    if viewModel.error != nil {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        Text(verbatim: strings.loadError)
          .vocalisFont(.communication)
          .vocalisForeground(.statusError)
        VocalisButton(.filled, action: { Task { await viewModel.load() } }) {
          Text(verbatim: strings.retry)
        }
        .accessibilityIdentifier(UrgentAccessibilityID.retry)
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(UrgentAccessibilityID.error)
    } else if viewModel.showsEmptyState {
      Text(verbatim: strings.noPhrases)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .accessibilityIdentifier(UrgentAccessibilityID.empty)
    } else {
      LazyVGrid(
        columns: Array(
          repeating: GridItem(.flexible(), spacing: VocalisSpacing.s), count: columnCount),
        spacing: VocalisSpacing.s
      ) {
        ForEach(Array(viewModel.phrases.enumerated()), id: \.element.id) { index, phrase in
          tile(phrase, number: index + 1)
        }
      }
    }
  }

  private var columnCount: Int {
    if dynamicTypeSize.isAccessibilitySize { return 1 }
    #if os(iOS)
      return horizontalSizeClass == .compact ? 2 : 3
    #else
      return 3
    #endif
  }

  private func tile(_ phrase: UrgentPhrase, number: Int) -> some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    let isBeingSpoken =
      viewModel.speaker.isSpeaking && viewModel.lastSpoken?.id == phrase.id
    return Button {
      Task { await viewModel.speak(phrase) }
    } label: {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        Text(verbatim: phrase.text)
          .vocalisFont(.title)
          .vocalisForeground(.textPrimary)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
        Image(systemName: isBeingSpoken ? "waveform" : "speaker.wave.2")
          .vocalisFont(.title)
          .vocalisForeground(.primary)
          .accessibilityHidden(true)
      }
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, minHeight: 138, maxHeight: .infinity, alignment: .topLeading)
      .contentShape(shape)
    }
    .buttonStyle(.plain)
    .background(VocalisColor.secondary.color, in: shape)
    .overlay {
      shape
        .strokeBorder(
          isBeingSpoken ? VocalisColor.primary.color : VocalisColor.border.color,
          lineWidth: isBeingSpoken ? 3 : VocalisBorderWidth.standard
        )
        .allowsHitTesting(false)
    }
    .vocalisFocusRing(in: shape)
    .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: [])
    .accessibilityHint(Text(verbatim: strings.phraseHint))
    .accessibilityAddTraits(isBeingSpoken ? .isSelected : [])
    .accessibilityIdentifier(UrgentAccessibilityID.phrase(id: phrase.id))
  }

  /// A different voice, or no speech at all, is never a silent surprise.
  @ViewBuilder
  private var notices: some View {
    if let notice = viewModel.speaker.voiceNotice {
      Label(voiceNoticeText(notice), systemImage: "speaker.slash")
        .vocalisFont(.callout)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier(UrgentAccessibilityID.voiceNotice)
    }
    if viewModel.speaker.failure != nil {
      Label(speakStrings.fallbackTitle, systemImage: "exclamationmark.triangle")
        .vocalisFont(.communication)
        .vocalisForeground(.statusError)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier(UrgentAccessibilityID.speakFailure)
    }
  }

  private var footer: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.m) { footerButtons }
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) { footerButtons }
    }
  }

  @ViewBuilder
  private var footerButtons: some View {
    if viewModel.lastSpoken != nil {
      VocalisButton(.filled, size: .large, action: { isShowingLarge = true }) {
        Label(strings.showItLarge, systemImage: "arrow.up.left.and.arrow.down.right")
      }
      .accessibilityIdentifier(UrgentAccessibilityID.showLarge)
    }
    if let onChangePhrases {
      VocalisButton(
        .outline,
        action: {
          Task { await viewModel.stop() }
          onChangePhrases()
        }
      ) {
        Label(strings.changePhrases, systemImage: "square.grid.2x2")
      }
      .accessibilityIdentifier(UrgentAccessibilityID.changePhrases)
    }
  }

  private func voiceNoticeText(_ notice: PhraseVoiceNotice) -> String {
    switch notice {
    case .usingFallback(let language, let voiceName):
      speakStrings.voiceFallbackText(language: language, voiceName: voiceName)
    case .noVoiceAvailable(let language):
      speakStrings.noVoiceText(language: language)
    }
  }

  private func close() {
    Task { await viewModel.stop() }
    onClose()
  }
}
