import VocalisContracts
import VocalisDesignSystem

/// Connects a ``StatusPresenter`` to the status banner.
///
/// Holds the production mapping from presenter state to banner content and the
/// Dismiss and Retry actions, so ``StatusBannerHost`` has no logic of its own
/// and tests exercise the same code the view runs.
///
/// Actions are addressed to a message ID. A button rendered for one message
/// never acts on a newer message that replaced it.
@MainActor
public struct StatusBannerBinding {
  private let presenter: any StatusPresenter
  private let strings: ShellStrings

  /// Creates a binding.
  public init(presenter: any StatusPresenter, strings: ShellStrings = .current) {
    self.presenter = presenter
    self.strings = strings
  }

  /// Content of the current message, or `nil` when the banner is hidden.
  public var content: StatusBannerContent? {
    presenter.currentMessage.map {
      StatusBannerContent(message: $0, canRetry: presenter.canRetry, strings: strings)
    }
  }

  /// Hides the banner only if `messageID` is still the current message.
  public func dismiss(messageID: StatusMessage.ID) {
    presenter.dismiss(messageID: messageID)
  }

  /// Runs Retry only if `messageID` is still the current message and offers
  /// Retry. Does nothing for a replaced or hidden message.
  public func retry(messageID: StatusMessage.ID) {
    guard presenter.currentMessage?.id == messageID, presenter.canRetry else {
      return
    }
    presenter.retry()
  }
}
