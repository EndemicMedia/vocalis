import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One history entry in the list: verbatim utterance text, source and time,
/// and the speak-again, save-as-phrase and delete actions (V2-T09, actions
/// since V3-T09).
///
/// The actions are plain buttons with icon and visible text label, at least
/// 44 pt tall, in logical order after the text: VoiceOver reads the utterance
/// first, then reaches speak, save as phrase and delete. The text is never
/// truncated by the layout (`fixedSize` lets it wrap at every Dynamic Type
/// size). While the entry is spoken, a visible "Speaking…" label with an icon
/// reports the state, never color alone (FR-096, NFR-034).
public struct HistoryRowView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  private let content: HistoryRowContent
  private let isSpeaking: Bool
  private let onSpeak: (() -> Void)?
  private let onSavePhrase: (() -> Void)?
  private let onDelete: () -> Void

  /// Creates the row.
  ///
  /// - Parameters:
  ///   - entry: Entry to show, exactly as recorded.
  ///   - strings: String source. Defaults to the system language.
  ///   - isSpeaking: Whether this entry is being spoken right now.
  ///   - onSpeak: Called when the speak action is activated, or `nil` to hide
  ///     it (no speech service injected).
  ///   - onSavePhrase: Called when the save-as-phrase action is activated, or
  ///     `nil` to hide it (no phrase repository injected).
  ///   - onDelete: Called when the delete action is activated.
  public init(
    entry: HistoryEntry,
    strings: HistoryStrings = HistoryStrings(),
    isSpeaking: Bool = false,
    onSpeak: (() -> Void)? = nil,
    onSavePhrase: (() -> Void)? = nil,
    onDelete: @escaping () -> Void
  ) {
    self.init(
      content: HistoryRowContent(entry: entry, strings: strings),
      isSpeaking: isSpeaking,
      onSpeak: onSpeak,
      onSavePhrase: onSavePhrase,
      onDelete: onDelete
    )
  }

  /// Creates the row from prebuilt content.
  public init(
    content: HistoryRowContent,
    isSpeaking: Bool = false,
    onSpeak: (() -> Void)? = nil,
    onSavePhrase: (() -> Void)? = nil,
    onDelete: @escaping () -> Void
  ) {
    self.content = content
    self.isSpeaking = isSpeaking
    self.onSpeak = onSpeak
    self.onSavePhrase = onSavePhrase
    self.onDelete = onDelete
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: content.text)
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier(content.rowIdentifier + "-text")

      Text(verbatim: content.metadataText)
        .vocalisFont(.footnote)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier(content.rowIdentifier + "-metadata")

      if isSpeaking {
        speakingStatus
      }

      actions
    }
    .vocalisPadding(VocalisSpacing.s)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(content.rowIdentifier)
  }

  // MARK: Speaking status

  /// Visible text and icon while the entry is spoken, so the state is never
  /// conveyed by audio or color alone (FR-096, NFR-034).
  private var speakingStatus: some View {
    Label {
      Text(verbatim: content.speakingLabel)
        .vocalisFont(.footnote)
    } icon: {
      Image(systemName: "speaker.wave.2.fill")
        .accessibilityHidden(true)
    }
    .vocalisForeground(.primary)
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: content.speakingLabel))
    .accessibilityIdentifier(content.speakingIdentifier)
  }

  // MARK: Actions

  /// At accessibility text sizes the labeled actions stack vertically at full
  /// width instead of squeezing into one row.
  @ViewBuilder
  private var actions: some View {
    if dynamicTypeSize.isAccessibilitySize {
      stackedActions
    } else {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) {
          speakButton
          copyButton
          savePhraseButton
          deleteButton
        }
        stackedActions
      }
    }
  }

  private var stackedActions: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      speakButton
      copyButton
      savePhraseButton
      deleteButton
    }
  }

  private var copyButton: some View {
    CopySentenceButton(text: content.text, identifier: content.rowIdentifier + "-copy")
      .buttonStyle(.plain)
      .vocalisForeground(.textPrimary)
  }

  @ViewBuilder
  private var speakButton: some View {
    if let onSpeak {
      actionButton(
        label: content.speakLabel,
        hint: content.speakHint,
        systemImage: "speaker.wave.2",
        identifier: content.speakIdentifier,
        isSelected: isSpeaking,
        action: onSpeak
      )
    }
  }

  @ViewBuilder
  private var savePhraseButton: some View {
    if let onSavePhrase {
      actionButton(
        label: content.savePhraseLabel,
        hint: content.savePhraseHint,
        systemImage: "plus.rectangle.on.rectangle",
        identifier: content.savePhraseIdentifier,
        isSelected: false,
        action: onSavePhrase
      )
    }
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

/// Content of one history row, built from an entry and the localized
/// strings, so the row view holds no literal text and the mapping is
/// testable without SwiftUI (V2-T09, actions since V3-T09).
public struct HistoryRowContent: Equatable, Sendable {
  /// Stable identity of the entry.
  public let id: UUID

  /// Utterance text, exactly as recorded (FR-099). Shown and spoken
  /// verbatim.
  public let text: String

  /// Localized name of the utterance source.
  public let sourceLabel: String

  /// Localized date and time of the entry.
  public let timestampText: String

  /// Source and time on one line, for display.
  public let metadataText: String

  /// Speak-again action label.
  public let speakLabel: String

  /// Speak-again action hint.
  public let speakHint: String

  /// Visible status while the entry is spoken.
  public let speakingLabel: String

  /// Save-as-phrase action label.
  public let savePhraseLabel: String

  /// Save-as-phrase action hint.
  public let savePhraseHint: String

  /// Delete action label.
  public let deleteLabel: String

  /// Delete action hint.
  public let deleteHint: String

  /// Accessibility identifier of the row container.
  public let rowIdentifier: String

  /// Accessibility identifier of the speak action.
  public let speakIdentifier: String

  /// Accessibility identifier of the save-as-phrase action.
  public let savePhraseIdentifier: String

  /// Accessibility identifier of the speaking status.
  public let speakingIdentifier: String

  /// Accessibility identifier of the delete action.
  public let deleteIdentifier: String

  /// Creates row content for `entry` with `strings`.
  ///
  /// - Parameters:
  ///   - entry: Entry to show.
  ///   - strings: String source.
  ///   - locale: Locale of the date text. Defaults to the current locale.
  ///   - timeZone: Time zone of the date text. Defaults to the current one.
  ///   - calendar: Calendar of the date text. Defaults to the current one.
  public init(
    entry: HistoryEntry,
    strings: HistoryStrings = HistoryStrings(),
    locale: Locale = .autoupdatingCurrent,
    timeZone: TimeZone = .autoupdatingCurrent,
    calendar: Calendar = .autoupdatingCurrent
  ) {
    self.id = entry.id
    self.text = entry.text
    self.sourceLabel = strings.sourceLabel(for: entry.source)
    self.timestampText = entry.createdAt.formatted(
      Date.FormatStyle(
        date: .abbreviated,
        time: .shortened,
        locale: locale,
        calendar: calendar,
        timeZone: timeZone
      ))
    self.metadataText = "\(timestampText) · \(sourceLabel)"
    self.speakLabel = strings.speakAction
    self.speakHint = strings.speakHint
    self.speakingLabel = strings.speakingLabel
    self.savePhraseLabel = strings.savePhraseAction
    self.savePhraseHint = strings.savePhraseHint
    self.deleteLabel = strings.deleteAction
    self.deleteHint = strings.deleteHint
    self.rowIdentifier = HistoryAccessibilityID.row(entry: entry)
    self.speakIdentifier = HistoryAccessibilityID.speak(entry: entry)
    self.savePhraseIdentifier = HistoryAccessibilityID.savePhrase(entry: entry)
    self.speakingIdentifier = HistoryAccessibilityID.speaking(entry: entry)
    self.deleteIdentifier = HistoryAccessibilityID.delete(entry: entry)
  }
}
