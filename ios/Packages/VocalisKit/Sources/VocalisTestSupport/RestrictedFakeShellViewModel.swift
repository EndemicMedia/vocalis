#if DEBUG
  import VocalisContracts

  /// Why ``RestrictedFakeShellViewModel`` refused a destination list.
  public enum RestrictedFakeShellError: Error, Sendable, Equatable {
    /// The list does not contain ``AppDestination/home``, which the
    /// ``ShellViewModel`` contract requires (`destinations` must contain
    /// home, otherwise `goHome()` can never succeed).
    case missingHome
  }

  /// Fake for the ``ShellViewModel`` contract with a restricted destination
  /// list, for testing the rejection path of the protocol-default
  /// `select(_:)` (`ShellViewModel/select(_:)` ignores destinations outside
  /// `destinations`). Split from ``FakeShellViewModel`` in response to R on
  /// V1-T09 so the default conformer keeps exercising the extension defaults
  /// for `destinations`, `select(_:)`, and `goHome()`.
  ///
  /// The initializer throws ``RestrictedFakeShellError/missingHome`` when
  /// `destinations` lacks ``AppDestination/home`` instead of trapping, so
  /// the invariant is regression-testable.
  @MainActor
  public final class RestrictedFakeShellViewModel: ShellViewModel {
    /// Destinations this shell offers, in display order. Always contains
    /// ``AppDestination/home`` (enforced at init).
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

    /// Creates the fake offering `destinations` at `selectedDestination`.
    ///
    /// - Throws: ``RestrictedFakeShellError/missingHome`` when
    ///   `destinations` does not contain ``AppDestination/home``.
    public init(
      selectedDestination: AppDestination = .home,
      destinations: [AppDestination],
      statusPresenter: any StatusPresenter = FakeStatusPresenter()
    ) throws(RestrictedFakeShellError) {
      guard destinations.contains(.home) else {
        throw .missingHome
      }
      self.destinations = destinations
      self.selectedDestination = selectedDestination
      self.statusPresenter = statusPresenter
    }

    /// Clears ``selectionHistory`` without changing the current destination.
    public func clearSelectionHistory() {
      selectionHistory.removeAll()
    }
  }
#endif
