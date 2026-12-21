import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One history entry in the list: verbatim utterance text, source and time,
/// and a delete action (V2-T09).
///
/// The delete action is a plain button with icon and visible text label, at
/// least 44 pt tall, in logical order after the text: VoiceOver reads the
/// utterance first, then reaches delete. The text is never truncated by the
/// layout (`fixedSize` lets it wrap at every Dynamic Type size).
public struct HistoryRowView: View {
  private let content: HistoryRowContent
  private let onDelete: () -> Void

  /// Creates the row.
  ///
  /// - Parameters:
  ///   - entry: Entry to show, exactly as recorded.
  ///   - strings: String source. Defaults to the system language.
  ///   - onDelete: Called when the delete action is activated.
  public init(
    entry: HistoryEntry,
    strings: HistoryStrings = HistoryStrings(),
    onDelete: @escaping () -> Void
  ) {
    self.init(content: HistoryRowContent(entry: entry, strings: strings), onDelete: onDelete)
  }

  /// Creates the row from prebuilt content.
  public init(content: HistoryRowContent, onDelete: @escaping () -> Void) {
    self.content = content
    self.onDelete = onDelete
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: content.text)
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)

      Text(verbatim: content.metadataText)
        .vocalisFont(.footnote)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)

      Button(action: onDelete) {
        Label {
          Text(verbatim: content.deleteLabel)
            .vocalisFont(.bodyEmphasized)
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "trash")
            .accessibilityHidden(true)
        }
        .vocalisTouchTarget()
        .vocalisPadding(VocalisSpacing.xs)
      }
      .buttonStyle(.plain)
      .vocalisForeground(.textPrimary)
      .accessibilityLabel(Text(verbatim: content.deleteLabel))
      .accessibilityHint(Text(verbatim: content.deleteHint))
      .accessibilityIdentifier(content.deleteIdentifier)
    }
    .vocalisPadding(VocalisSpacing.s)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(content.rowIdentifier)
  }
}

/// Content of one history row, built from an entry and the localized
/// strings, so the row view holds no literal text and the mapping is
/// testable without SwiftUI (V2-T09).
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

  /// Delete action label.
  public let deleteLabel: String

  /// Delete action hint.
  public let deleteHint: String

  /// Accessibility identifier of the row container.
  public let rowIdentifier: String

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
    self.deleteLabel = strings.deleteAction
    self.deleteHint = strings.deleteHint
    self.rowIdentifier = HistoryAccessibilityID.row(entry: entry)
    self.deleteIdentifier = HistoryAccessibilityID.delete(entry: entry)
  }
}
