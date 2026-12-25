#if DEBUG
  import VocalisContracts

  /// Fake for the ``StatusPresenter`` contract.
  ///
  /// Deterministic and synchronous. Records every presented message and every
  /// dismissal and retry that acted on a shown message, so tests can assert on
  /// what the shell would have displayed.
  @MainActor
  public final class FakeStatusPresenter: StatusPresenter {
    /// Message on screen now, or `nil` when hidden.
    public private(set) var currentMessage: StatusMessage?

    /// Every message passed to ``present(_:retry:)``, in order.
    public private(set) var presentedMessages: [StatusMessage] = []

    /// IDs of messages hidden by ``dismiss()``, in order.
    public private(set) var dismissedMessageIDs: [StatusMessage.ID] = []

    /// IDs of messages whose retry action ran through ``retry()``, in order.
    public private(set) var retriedMessageIDs: [StatusMessage.ID] = []

    private var retryAction: StatusRetryAction?

    /// Creates the fake with no message shown.
    public init() {}

    /// Whether the current message offers Retry.
    public var canRetry: Bool {
      currentMessage != nil && retryAction != nil
    }

    /// Shows `message` and stores `retry`, replacing any current message.
    public func present(_ message: StatusMessage, retry: StatusRetryAction?) {
      presentedMessages.append(message)
      currentMessage = message
      retryAction = retry
    }

    /// Hides the current message and drops its retry action.
    public func dismiss() {
      guard let message = currentMessage else {
        return
      }
      dismissedMessageIDs.append(message.id)
      currentMessage = nil
      retryAction = nil
    }

    /// Hides any current message, drops its retry action, and clears every
    /// recording. Added in V1-T09 so one fake can be reused between arrange
    /// phases of a test without leaking recorded messages.
    public func reset() {
      currentMessage = nil
      retryAction = nil
      presentedMessages.removeAll()
      dismissedMessageIDs.removeAll()
      retriedMessageIDs.removeAll()
    }

    /// Hides the current message, then runs its retry action.
    public func retry() {
      guard let message = currentMessage, let action = retryAction else {
        return
      }
      retriedMessageIDs.append(message.id)
      currentMessage = nil
      retryAction = nil
      action()
    }
  }
#endif
