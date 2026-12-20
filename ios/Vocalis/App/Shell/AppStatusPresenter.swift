import Observation
import VocalisContracts

/// The app's ``StatusPresenter``: one shell-level status message at a time.
///
/// Feature view models and services report through `any StatusPresenter`;
/// `VocalisShellView` shows the banner while ``currentMessage`` is set.
/// Semantics follow the frozen contract: presenting replaces the message and
/// its retry action, dismiss drops both, and retry hides the message before
/// it runs the action, so the action may present a new message.
@Observable
@MainActor
final class AppStatusPresenter: StatusPresenter {
  /// Message on screen now, or `nil` when the banner is hidden.
  private(set) var currentMessage: StatusMessage?

  private var retryAction: StatusRetryAction?

  /// Creates the presenter with no message shown.
  init() {}

  /// Whether the current message offers Retry.
  var canRetry: Bool {
    currentMessage != nil && retryAction != nil
  }

  /// Shows `message`, replacing any current message and its retry action.
  func present(_ message: StatusMessage, retry: StatusRetryAction?) {
    currentMessage = message
    retryAction = retry
    let severity = message.severity.rawValue
    let key = message.messageKey
    // The message key is a localization key, never user content (NFR-023).
    Log.ui.info(
      "status.present severity=\(severity, privacy: .public) key=\(key, privacy: .public)"
    )
  }

  /// Hides the current message and drops its retry action.
  func dismiss() {
    guard currentMessage != nil else {
      return
    }
    currentMessage = nil
    retryAction = nil
  }

  /// Hides the current message, then runs its retry action once.
  func retry() {
    guard currentMessage != nil, let action = retryAction else {
      return
    }
    currentMessage = nil
    retryAction = nil
    action()
  }
}
