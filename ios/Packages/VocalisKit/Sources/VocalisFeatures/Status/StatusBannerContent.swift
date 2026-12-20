import VocalisContracts
import VocalisDesignSystem

/// Everything the status banner shows and speaks for one message.
///
/// A plain value built from a ``StatusMessage``, the shell strings, and the
/// design-system status style, so the state mapping is testable without a
/// view. Every severity carries an icon, a visible severity label, and the
/// message text, so the banner never relies on color alone (FR-096, NFR-036).
public struct StatusBannerContent: Sendable, Equatable {
  /// Identity of the message shown. A new ID means VoiceOver announces again.
  public let messageID: StatusMessage.ID

  /// Severity of the message.
  public let severity: StatusSeverity

  /// SF Symbol of the icon. Decorative: the severity label and text carry the
  /// meaning.
  public let symbolName: String

  /// Color role of the icon and severity label.
  public let color: VocalisColor

  /// Visible and spoken label of the severity, for example "Error".
  public let severityLabel: String

  /// Message text.
  public let text: String

  /// Accessibility label of the message: severity label, then text.
  public let accessibilityLabel: String

  /// Text VoiceOver speaks when this message appears.
  public var announcement: String { accessibilityLabel }

  /// Whether the Retry button is shown.
  public let showsRetry: Bool

  /// Dismiss button title and hint.
  public let dismissLabel: String
  public let dismissHint: String

  /// Retry button title and hint.
  public let retryLabel: String
  public let retryHint: String

  /// Builds the content of `message`.
  ///
  /// - Parameters:
  ///   - message: Message to show.
  ///   - canRetry: Whether the presenter offers Retry for it.
  ///   - strings: Shell string source.
  public init(message: StatusMessage, canRetry: Bool, strings: ShellStrings = .current) {
    let style = VocalisStatusStyle.style(for: message.severity)
    let severityLabel = strings.severityLabel(for: message.severity)
    let text = strings.message(for: message)
    self.messageID = message.id
    self.severity = message.severity
    self.symbolName = style.symbolName
    self.color = style.color
    self.severityLabel = severityLabel
    self.text = text
    self.accessibilityLabel = "\(severityLabel). \(text)"
    self.showsRetry = canRetry
    self.dismissLabel = strings.string(ShellStringKey.dismissAction)
    self.dismissHint = strings.string(ShellStringKey.dismissHint)
    self.retryLabel = strings.string(ShellStringKey.retryAction)
    self.retryHint = strings.string(ShellStringKey.retryHint)
  }
}

/// Accessibility identifiers of the status banner, for UI tests.
public enum StatusBannerIdentifier {
  /// Banner container.
  public static let banner = "status-banner"

  /// Combined severity and message text.
  public static let message = "status-banner-message"

  /// Dismiss button.
  public static let dismiss = "status-banner-dismiss"

  /// Retry button.
  public static let retry = "status-banner-retry"
}
