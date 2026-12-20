import VocalisContracts

/// Accessibility identifiers the shell sets, shared with UI tests by value.
///
/// `tab(_:)` and `screen(_:)` follow the convention frozen with
/// ``AppDestination`` in V1-T01 (`tab-<rawValue>`, `screen-<rawValue>`). The
/// constants move to `VocalisDesignSystem` with V1-T06; the shell then reads
/// them from there.
enum ShellAccessibilityID {
  /// Tab bar and sidebar item of `destination`.
  static func tab(_ destination: AppDestination) -> String {
    "tab-\(destination.rawValue)"
  }

  /// Root screen of `destination`.
  static func screen(_ destination: AppDestination) -> String {
    "screen-\(destination.rawValue)"
  }

  /// Shell status banner container.
  static let statusBanner = "shell-status-banner"

  /// Dismiss button of the status banner.
  static let statusDismiss = "shell-status-dismiss"

  /// Retry button of the status banner.
  static let statusRetry = "shell-status-retry"

  /// V0 placeholder identifiers. E2E-00 still waits on them; V1-T10 moves
  /// E2E-00 to the shell identifiers, after which these can go.
  static let placeholderRoot = "vocalis.placeholder.root"
  static let placeholderTitle = "vocalis.placeholder.title"
  static let placeholderTestMode = "vocalis.placeholder.testMode"
}

/// SF Symbol of each destination in the tab bar and sidebar. The tab title is
/// always shown with it, so the symbol is never the only label.
enum ShellDestinationSymbol {
  static func name(for destination: AppDestination) -> String {
    switch destination {
    case .communicate:
      "bubble.left.and.bubble.right"
    case .phrases:
      "text.quote"
    case .history:
      "clock"
    case .personalize:
      "person.crop.circle"
    case .settings:
      "gearshape"
    }
  }
}

/// Fixed shell texts that are not translated.
enum ShellBrand {
  /// Product name, the same in every language.
  static let appName = "Vocalis"

  /// Marker shown only in test mode, so UI tests can confirm the launch flag
  /// reached the view tree. Never visible to users.
  static let testModeMarker = "Test mode"
}
