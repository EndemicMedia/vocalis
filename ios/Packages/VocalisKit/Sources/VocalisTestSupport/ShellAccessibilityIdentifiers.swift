#if DEBUG
  import VocalisContracts

  /// Accessibility identifiers of the app shell, shared by tests.
  ///
  /// This target depends on `VocalisContracts` only, so the constants live here
  /// instead of in `VocalisDesignSystem`. Values mirror the convention frozen
  /// with ``AppDestination`` in V1-T01 (`tab-<rawValue>`, `screen-<rawValue>`,
  /// V1-T06) and the interim shell identifiers in the app target (V1-T03).
  /// `VocalisUITests` links no package product, so UI tests still use the same
  /// strings as literals; the unit tests here pin those literals so drift
  /// fails loudly instead of silently breaking E2E queries.
  public enum ShellAccessibilityIdentifiers {
    /// Tab bar or sidebar item of `destination`, for example `tab-communicate`.
    public static func tab(_ destination: AppDestination) -> String {
      "tab-\(destination.rawValue)"
    }

    /// Root screen container of `destination`, for example `screen-communicate`.
    public static func screen(_ destination: AppDestination) -> String {
      "screen-\(destination.rawValue)"
    }

    /// Shell status banner container.
    public static let statusBanner = "shell-status-banner"

    /// Dismiss button of the status banner.
    public static let statusDismiss = "shell-status-dismiss"

    /// Retry button of the status banner.
    public static let statusRetry = "shell-status-retry"

    /// Root of the V0 placeholder screen that E2E-00 still waits on.
    public static let placeholderRoot = "vocalis.placeholder.root"

    /// Title of the V0 placeholder screen.
    public static let placeholderTitle = "vocalis.placeholder.title"

    /// Test-mode marker of the V0 placeholder screen.
    public static let placeholderTestMode = "vocalis.placeholder.testMode"

    /// Every shell identifier in display order: tabs, screens, status, placeholder.
    public static var all: [String] {
      AppDestination.allCases.map { tab($0) }
        + AppDestination.allCases.map { screen($0) }
        + [
          statusBanner, statusDismiss, statusRetry, placeholderRoot, placeholderTitle,
          placeholderTestMode,
        ]
    }
  }
#endif
