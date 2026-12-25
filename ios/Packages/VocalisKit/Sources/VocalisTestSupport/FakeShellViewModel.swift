#if DEBUG
  import VocalisContracts

  /// Fake for the ``ShellViewModel`` contract: the default conformer.
  ///
  /// Provides only the protocol requirements (`selectedDestination`,
  /// `statusPresenter`). It deliberately does not store `destinations` and
  /// does not implement `select(_:)` or `goHome()`, so tests against it
  /// exercise the frozen protocol-extension defaults (`destinations` is
  /// ``AppDestination/allCases``). Records every change of
  /// ``selectedDestination`` in ``selectionHistory``.
  ///
  /// For a restricted destination list use ``RestrictedFakeShellViewModel``;
  /// splitting the two keeps default-behavior coverage honest (R on V1-T09).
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

    /// Clears ``selectionHistory`` without changing the current destination.
    public func clearSelectionHistory() {
      selectionHistory.removeAll()
    }
  }
#endif
