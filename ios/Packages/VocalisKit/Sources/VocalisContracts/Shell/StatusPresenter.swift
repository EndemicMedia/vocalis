import Foundation

/// Severity of a shell status message.
///
/// The status banner (V1-T08) pairs every severity with an icon and text and
/// never uses color alone (FR-096). Declaration order runs from least to most
/// severe.
public enum StatusSeverity: String, Sendable, CaseIterable {
  /// Neutral information.
  case info

  /// An action finished as expected.
  case success

  /// Something may need attention; the current flow can continue.
  case warning

  /// An action failed. The message should offer a next action, such as retry
  /// (`06-ux-accessibility.md`, section 8).
  case error
}

/// One message for the shell status banner.
///
/// Carries a localization key, never user content: the banner resolves
/// ``messageKey`` in the shell string table (V1-T05), and the key may appear
/// in logs as an event code (NFR-023).
public struct StatusMessage: Sendable, Equatable, Identifiable {
  /// Identity of this occurrence. Presenting the same key again with a new
  /// `id` counts as a new message, so the banner announces it again.
  public let id: UUID

  /// How severe the message is.
  public let severity: StatusSeverity

  /// Localization key of the message text, for example
  /// `status.tts.voiceMissing`.
  public let messageKey: String

  /// Creates a message. Pass a fixed `id` in tests for deterministic values.
  public init(id: UUID = UUID(), severity: StatusSeverity, messageKey: String) {
    self.id = id
    self.severity = severity
    self.messageKey = messageKey
  }
}

/// Action a status message offers as its Retry button.
public typealias StatusRetryAction = @MainActor @Sendable () -> Void

/// Shows shell-level status and errors.
///
/// Feature view models and services report status through this protocol and
/// never through a concrete banner or the shell view model. The shell reaches
/// it through ``ShellViewModel/statusPresenter`` and wires the banner's
/// dismiss and retry buttons to ``dismiss()`` and ``retry()``.
///
/// One message at a time: presenting replaces the current message and its
/// retry action. Conformers are main-actor classes; app implementations should
/// be `@Observable`. Fakes live in `VocalisTestSupport`
/// (`FakeStatusPresenter`).
@MainActor
public protocol StatusPresenter: AnyObject, Sendable {
  /// Message on screen now, or `nil` when the banner is hidden.
  var currentMessage: StatusMessage? { get }

  /// Whether the current message offers Retry. `false` when no message is
  /// shown.
  var canRetry: Bool { get }

  /// Shows `message`, replacing any current message. `retry` runs when the
  /// user chooses Retry; `nil` means the message offers no Retry.
  func present(_ message: StatusMessage, retry: StatusRetryAction?)

  /// Hides the current message and drops its retry action. Does nothing when
  /// no message is shown.
  func dismiss()

  /// Hides the current message, then runs its retry action. Hiding first lets
  /// the action present a new message. Does nothing when ``canRetry`` is
  /// `false`.
  func retry()
}

extension StatusPresenter {
  /// Shows `message` without a Retry action.
  public func present(_ message: StatusMessage) {
    present(message, retry: nil)
  }

  /// Hides the current message only if it is the one with `messageID`.
  ///
  /// A reporter uses this to withdraw its own message without hiding a newer
  /// one that replaced it.
  public func dismiss(messageID: StatusMessage.ID) {
    guard currentMessage?.id == messageID else {
      return
    }
    dismiss()
  }
}
