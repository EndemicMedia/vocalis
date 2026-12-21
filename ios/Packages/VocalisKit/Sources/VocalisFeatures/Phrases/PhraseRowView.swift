import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One phrase in the list: verbatim text, tags, and favorite, edit and
/// delete actions (V2-T08).
///
/// Actions are plain buttons with icon and visible text labels, at least
/// 44 pt tall, in logical order after the text: VoiceOver reads the phrase
/// first, then reaches favorite, edit and delete. The favorite state is
/// never shown by color or fill alone: the label changes between the
/// localized add and remove texts and the selected trait is set.
public struct PhraseRowView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  private let content: PhraseRowContent
  private let onToggleFavorite: () -> Void
  private let onEdit: () -> Void
  private let onDelete: () -> Void

  /// Creates the row.
  ///
  /// - Parameters:
  ///   - phrase: Phrase to show, exactly as authored.
  ///   - strings: String source. Defaults to the system language.
  ///   - onToggleFavorite: Called when the favorite action is activated.
  ///   - onEdit: Called when the edit action is activated.
  ///   - onDelete: Called when the delete action is activated.
  public init(
    phrase: PhraseItem,
    strings: PhrasesStrings = PhrasesStrings(),
    onToggleFavorite: @escaping () -> Void,
    onEdit: @escaping () -> Void,
    onDelete: @escaping () -> Void
  ) {
    self.content = PhraseRowContent(phrase: phrase, strings: strings)
    self.onToggleFavorite = onToggleFavorite
    self.onEdit = onEdit
    self.onDelete = onDelete
  }

  /// Creates the row from prebuilt content.
  public init(
    content: PhraseRowContent,
    onToggleFavorite: @escaping () -> Void,
    onEdit: @escaping () -> Void,
    onDelete: @escaping () -> Void
  ) {
    self.content = content
    self.onToggleFavorite = onToggleFavorite
    self.onEdit = onEdit
    self.onDelete = onDelete
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: content.text)
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)

      if !content.tagsText.isEmpty {
        Text(verbatim: content.tagsText)
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      // At accessibility text sizes the three labeled actions stack
      // vertically at full width instead of squeezing into one row.
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: VocalisSpacing.s) {
          favoriteButton
          editButton
          deleteButton
        }
      } else {
        HStack(spacing: VocalisSpacing.s) {
          favoriteButton
          editButton
          deleteButton
        }
      }
    }
    .vocalisPadding(VocalisSpacing.s)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(content.rowIdentifier)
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
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Label {
        Text(verbatim: label)
          .vocalisFont(.bodyEmphasized)
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: systemImage)
          .accessibilityHidden(true)
      }
      .vocalisTouchTarget()
      .vocalisPadding(VocalisSpacing.xs)
    }
    .buttonStyle(.plain)
    .vocalisForeground(.textPrimary)
    .accessibilityLabel(Text(verbatim: label))
    .accessibilityHint(Text(verbatim: hint))
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityIdentifier(identifier)
  }
}
