import VocalisContracts

/// Fake for the ``ShellViewModel`` contract.
///
/// Uses the protocol's default ``ShellViewModel/destinations``,
/// ``ShellViewModel/select(_:)`` and ``ShellViewModel/goHome()``, so tests
/// against it exercise the frozen default behavior. Records every change of
/// ``selectedDestination`` in ``selectionHistory``.
@MainActor
public final class FakeShellViewModel: ShellViewModel {
  /// Destination on screen now. Starts at ``AppDestination/home`` unless the
  /// initializer sets another one.
  public var selectedDestination: AppDestination {
    didSet {
      selectionHistory.append(selectedDestination)
    }
  }

  /// Every value assigned to ``selectedDestination`` since creation, in
  /// order. Rejected selections never appear here.
  public private(set) var selectionHistory: [AppDestination] = []

  /// Status display of this shell; a ``FakeStatusPresenter`` by default.
  public let statusPresenter: any StatusPresenter

  /// Creates the fake at `selectedDestination` with `statusPresenter`.
  public init(
    selectedDestination: AppDestination = .home,
    statusPresenter: any StatusPresenter = FakeStatusPresenter()
  ) {
    self.selectedDestination = selectedDestination
    self.statusPresenter = statusPresenter
  }
}
