import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One phrase in the list: verbatim text, tags, and speak, favorite, edit
/// and delete actions (V2-T08, speak since V3-T05).
///
/// Actions are design-system buttons with icon and visible text labels, at least
/// 44 pt tall, in logical order after the text: VoiceOver reads the phrase
/// first, then reaches speak, favorite, edit and delete. The phrase summary
/// itself is the speak button when the host wires the speak pipeline, so a
/// tap on the text speaks immediately. The favorite state is never shown by
/// color or fill alone: the label changes between the localized add and
/// remove texts and the selected trait is set.
public struct PhraseRowView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  private let content: PhraseRowContent
  private let canvasStrings = CanvasStrings()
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
    onShowLarge: (@MainActor () -> Void)? = nil
  ) {
    self.content = PhraseRowContent(phrase: phrase, strings: strings)
    self.onToggleFavorite = onToggleFavorite
    self.onEdit = onEdit
    self.onDelete = onDelete
    self.onSpeak = onSpeak
    self.onShowLarge = onShowLarge
  }

  /// Creates the row from prebuilt content.
  public init(
    content: PhraseRowContent,
    onToggleFavorite: @escaping @MainActor () -> Void,
    onEdit: @escaping @MainActor () -> Void,
    onDelete: @escaping @MainActor () -> Void,
    onSpeak: (@MainActor () -> Void)? = nil,
    onShowLarge: (@MainActor () -> Void)? = nil
  ) {
    self.content = content
    self.onToggleFavorite = onToggleFavorite
    self.onEdit = onEdit
    self.onDelete = onDelete
    self.onSpeak = onSpeak
    self.onShowLarge = onShowLarge
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      phraseSummary

      // At accessibility text sizes the three labeled actions stack
      // vertically at full width instead of squeezing into one row.
      if dynamicTypeSize.isAccessibilitySize {
        stackedActions
      } else {
        ViewThatFits(in: .horizontal) {
          HStack(spacing: VocalisSpacing.s) {
            showLargeButton
            copyButton
            favoriteButton
            editButton
            deleteButton
          }
          stackedActions
        }
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(content.rowIdentifier)
  }

  private var stackedActions: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      showLargeButton
      copyButton
      favoriteButton
      editButton
      deleteButton
    }
  }

  private var copyButton: some View {
    CopySentenceButton(text: content.text, identifier: content.rowIdentifier + "-copy")
      .buttonStyle(.bordered)
      .buttonBorderShape(.capsule)
      .tint(VocalisColor.secondary.color)
      .vocalisForeground(.textPrimary)
  }

  @ViewBuilder
  private var showLargeButton: some View {
    if let onShowLarge {
      VocalisButton(.plain, size: .small, action: onShowLarge) {
        actionLabel(
          canvasStrings.string(CanvasStringKey.showLarge),
          systemImage: "arrow.up.left.and.arrow.down.right")
      }
      .accessibilityIdentifier(content.rowIdentifier + "-showlarge")
    }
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

  // MARK: Summary

  /// Text and tags of the phrase. Becomes the speak button when the host
  /// wires the speak pipeline, so the primary content is the primary action.
  @ViewBuilder
  private var phraseSummary: some View {
    if let onSpeak {
      Button(action: onSpeak) {
        HStack(alignment: .top, spacing: VocalisSpacing.s) {
          summaryText
          Image(systemName: "speaker.wave.2")
            .vocalisFont(.communication)
            .vocalisForeground(.primary)
            .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .vocalisTouchTarget()
      .accessibilityHint(Text(verbatim: content.speakHint))
      .accessibilityIdentifier(content.speakIdentifier)
    } else {
      summaryText
    }
  }

  private var summaryText: some View {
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
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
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
