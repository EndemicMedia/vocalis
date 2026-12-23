import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The Urgent stage (section 6.3): curated phrases, one tap each.
///
/// Solid, never glass. It closes with Close or Escape, not with a tap outside,
/// and closing stops its speech so none runs without a Stop button.
public struct UrgentBoard: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  @State private var model: UrgentBoardModel
  private let strings: CanvasStrings
  private let onClose: @MainActor () -> Void

  public init(
    provider: (any UrgentPhraseProvider)? = nil,
    ttsService: (any TTSService)? = nil,
    language: LanguageTag = UrgentBoardModel.language(),
    strings: CanvasStrings = CanvasStrings(),
    onClose: @escaping @MainActor () -> Void
  ) {
    _model = State(
      initialValue: UrgentBoardModel(
        provider: provider, ttsService: ttsService, language: language))
    self.strings = strings
    self.onClose = onClose
  }

  public var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: VocalisSpacing.m) {
          header
          if model.hasFailed {
            Text(strings.string(CanvasStringKey.urgentFailed))
              .vocalisFont(.bodyEmphasized)
              .vocalisForeground(.statusError)
          }
          tiles(columns: columns(width: proxy.size.width))
        }
        .vocalisPadding(VocalisSpacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .vocalisBackground(.surface)
    .overlay {
      Rectangle()
        .strokeBorder(VocalisColor.statusError.color, lineWidth: 3)
        .allowsHitTesting(false)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(CanvasAccessibilityID.urgentBoard)
    .accessibilityAction(.escape) { close() }
    .task { await model.load() }
  }

  private var header: some View {
    let layout =
      dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
      : AnyLayout(HStackLayout(alignment: .top, spacing: VocalisSpacing.m))
    return layout {
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        Text(strings.string(CanvasStringKey.urgent))
          .vocalisFont(.title)
          .vocalisForeground(.textPrimary)
          .accessibilityAddTraits(.isHeader)
        Text(strings.string(CanvasStringKey.urgentNotice))
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      VocalisButton(.stop, isStopActive: model.speakingID != nil) {
        Task { await model.stop() }
      } label: {
        Text(strings.string(CanvasStringKey.urgentStop))
      }
      .accessibilityIdentifier(CanvasAccessibilityID.urgentStop)
      VocalisButton(.outline) {
        close()
      } label: {
        Text(strings.string(CanvasStringKey.urgentClose))
      }
      .keyboardShortcut(.cancelAction)
      .accessibilityIdentifier(CanvasAccessibilityID.urgentClose)
    }
  }

  private func columns(width: CGFloat) -> Int {
    if dynamicTypeSize.isAccessibilitySize { return 1 }
    return width >= CanvasMetrics.railMinimumWidth ? 3 : 2
  }

  @ViewBuilder
  private func tiles(columns: Int) -> some View {
    if model.hasLoaded, model.phrases.isEmpty {
      Text(strings.string(CanvasStringKey.urgentEmpty))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .accessibilityIdentifier(CanvasAccessibilityID.urgentEmpty)
    } else {
      // Not lazy: every tile is in the accessibility tree.
      Grid(horizontalSpacing: VocalisSpacing.m, verticalSpacing: VocalisSpacing.m) {
        ForEach(Array(stride(from: 0, to: model.phrases.count, by: columns)), id: \.self) { start in
          GridRow {
            ForEach(start..<min(start + columns, model.phrases.count), id: \.self) { index in
              tile(model.phrases[index], number: index + 1)
            }
          }
        }
      }
    }
  }

  private func tile(_ phrase: UrgentPhrase, number: Int) -> some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    return Button {
      Task { await model.speak(phrase) }
    } label: {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        Text(verbatim: phrase.text)
          .vocalisFont(.title)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
        Image(
          systemName: model.speakingID == phrase.id ? "speaker.wave.3.fill" : "speaker.wave.2"
        )
        .accessibilityHidden(true)
      }
      .vocalisForeground(.textPrimary)
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, minHeight: 138, maxHeight: .infinity, alignment: .topLeading)
      .overlay {
        shape.strokeBorder(VocalisColor.border.color, lineWidth: VocalisBorderWidth.strong)
      }
      .contentShape(shape)
    }
    .buttonStyle(.plain)
    .vocalisFocusRing(in: shape)
    // Command-U, then 1 to 6 (section 9.3).
    .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: [])
    .accessibilityIdentifier(CanvasAccessibilityID.urgentPhrase(phrase.id.uuidString))
  }

  private func close() {
    Task { await model.stop() }
    onClose()
  }
}
