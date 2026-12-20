import VocalisContracts

/// Fake for the ``ShellViewModel`` contract.
///
/// Uses the protocol's default ``ShellViewModel/select(_:)`` and
/// ``ShellViewModel/goHome()``, so tests against it exercise the frozen
/// default behavior. Records every change of ``selectedDestination`` in
/// ``selectionHistory``.
///
/// Earlier versions relied on the protocol default for ``destinations``.
/// Since V1-T09 the fake stores the list it was created with: the default
/// is still ``AppDestination/allCases``, and a restricted list now lets
/// tests exercise the rejection path of ``ShellViewModel/select(_:)``
/// through the fake itself instead of a private stub. The list must contain
/// ``AppDestination/home``, as the contract requires.
@MainActor
public final class FakeShellViewModel: ShellViewModel {
  /// Destinations this shell offers, in display order.
  public let destinations: [AppDestination]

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

  /// Creates the fake at `selectedDestination`, offering `destinations`,
  /// with `statusPresenter`.
  public init(
    selectedDestination: AppDestination = .home,
    destinations: [AppDestination] = AppDestination.allCases,
    statusPresenter: any StatusPresenter = FakeStatusPresenter()
  ) {
    self.destinations = destinations
    self.selectedDestination = selectedDestination
    self.statusPresenter = statusPresenter
  }

  /// Clears ``selectionHistory`` without changing the current destination.
  public func clearSelectionHistory() {
    selectionHistory.removeAll()
  }
}
