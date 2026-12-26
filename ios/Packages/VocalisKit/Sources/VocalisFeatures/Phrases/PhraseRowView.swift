import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One phrase tile (section 6.5).
///
/// Outside Edit mode the whole tile is the speak button; Copy, Show large and
/// Change are behind a long press and the VoiceOver actions. In Edit mode it
/// does not speak and shows the favourite star, Change and Delete by name. The
/// favourite state is never shown by colour or fill alone: the label changes
/// and the selected trait is set.
public struct PhraseRowView: View {
  private static let minimumHeight: CGFloat = 92

  private let content: PhraseRowContent
  private let canvasStrings = CanvasStrings()
  private let copyStrings = CopySentenceStrings()
  private let isEditing: Bool
  private let isSpeaking: Bool
  private let onToggleFavorite: @MainActor () -> Void
  private let onEdit: @MainActor () -> Void
  private let onDelete: @MainActor () -> Void
  private let onSpeak: (@MainActor () -> Void)?
  private let onShowLarge: (@MainActor () -> Void)?

  /// Creates the row.
  ///
  /// - Parameters:
  ///   - phrase: Phrase to show, exactly as authored.
  ///   - strings: String source. Defaults to the system language.
  ///   - onToggleFavorite: Called when the favorite action is activated.
  ///   - onEdit: Called when the edit action is activated.
  ///   - onDelete: Called when the delete action is activated.
  ///   - onSpeak: Called when the phrase summary is tapped, or `nil` to keep
  ///     the summary as plain text (V3-T05).
  ///   - onShowLarge: Opens Show large, or `nil` to leave the action out.
  public init(
    phrase: PhraseItem,
    strings: PhrasesStrings = PhrasesStrings(),
    onToggleFavorite: @escaping @MainActor () -> Void,
    onEdit: @escaping @MainActor () -> Void,
    onDelete: @escaping @MainActor () -> Void,
    onSpeak: (@MainActor () -> Void)? = nil,
    onShowLarge: (@MainActor () -> Void)? = nil,
    isEditing: Bool = false,
    isSpeaking: Bool = false
  ) {
    self.isEditing = isEditing
    self.isSpeaking = isSpeaking
    self.content = PhraseRowContent(phrase: phrase, strings: strings)
    self.onToggleFavorite = onToggleFavorite
    self.onEdit = onEdit
    self.onDelete = onDelete
    self.onSpeak = onSpeak
    self.onShowLarge = onShowLarge
  }

  public var body: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      if isEditing {
        summary.accessibilityElement(children: .combine)
        editActions
      } else {
        speakTile
      }
    }
    .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: .leading)
    .vocalisSurface(.card, in: shape)
    .overlay {
      if isSpeaking {
        shape.strokeBorder(VocalisColor.primary.color, lineWidth: VocalisBorderWidth.strong)
          .allowsHitTesting(false)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(content.rowIdentifier)
  }

  // MARK: Speak

  private var speakTile: some View {
    Button {
      onSpeak?()
    } label: {
      summary
        .frame(minHeight: Self.minimumHeight)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .vocalisFocusRing()
    .contextMenu { moreActions }
    .accessibilityHint(Text(verbatim: content.speakHint))
    .accessibilityIdentifier(content.speakIdentifier)
    .accessibilityActions { moreActions }
  }

  @ViewBuilder
  private var moreActions: some View {
    CopySentenceButton(
      text: content.text, identifier: content.rowIdentifier + "-copy", strings: copyStrings)
    if let onShowLarge {
      Button(canvasStrings.string(CanvasStringKey.showLarge), action: onShowLarge)
        .accessibilityIdentifier(content.rowIdentifier + "-showlarge")
    }
    Button(content.editLabel, action: onEdit)
  }

  private var summary: some View {
    HStack(alignment: .top, spacing: VocalisSpacing.s) {
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        Text(verbatim: content.text)
          .vocalisFont(.communication)
          .vocalisForeground(.textPrimary)
        if !content.tagsText.isEmpty {
          Text(verbatim: content.tagsText)
            .vocalisFont(.callout)
            .vocalisForeground(.textSecondary)
        }
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      if !isEditing {
        Image(systemName: isSpeaking ? "waveform" : "speaker.wave.2")
          .vocalisFont(.communication)
          .vocalisForeground(.primary)
          .accessibilityHidden(true)
      }
    }
    .vocalisPadding(VocalisSpacing.m)
  }

  // MARK: Edit mode

  private var editActions: some View {
    VocalisFlowLayout(spacing: VocalisSpacing.s) {
      favoriteButton
      editButton
      deleteButton
    }
    .vocalisPadding(VocalisSpacing.m)
  }

  private func actionLabel(_ title: String, systemImage: String) -> some View {
    Label {
      Text(verbatim: title)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: systemImage)
        .accessibilityHidden(true)
    }
  }

  private var favoriteButton: some View {
    actionButton(
      label: content.favoriteActionLabel,
      hint: content.favoriteActionHint,
      systemImage: content.favoriteSystemImage,
      identifier: content.favoriteIdentifier,
      isSelected: content.isFavorite,
      action: onToggleFavorite
    )
  }

  private var editButton: some View {
    actionButton(
      label: content.editLabel,
      hint: content.editHint,
      systemImage: "pencil",
      identifier: content.editIdentifier,
      isSelected: false,
      action: onEdit
    )
  }

  private var deleteButton: some View {
    actionButton(
      label: content.deleteLabel,
      hint: content.deleteHint,
      systemImage: "trash",
      identifier: content.deleteIdentifier,
      isSelected: false,
      action: onDelete
    )
  }

  private func actionButton(
    label: String,
    hint: String,
    systemImage: String,
    identifier: String,
    isSelected: Bool,
    action: @escaping @MainActor () -> Void
  ) -> some View {
    VocalisButton(.plain, size: .small, action: action) {
      actionLabel(label, systemImage: systemImage)
    }
    .accessibilityLabel(Text(verbatim: label))
    .accessibilityHint(Text(verbatim: hint))
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityIdentifier(identifier)
  }
}
