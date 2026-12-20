import VocalisContracts

/// Stable accessibility identifiers of the app shell.
///
/// UI tests (E2E-01, accessibility smoke) find shell controls through these
/// values, so they never change after release of V1. Identifiers are derived
/// from ``AppDestination/rawValue``, which is frozen.
///
/// | Element | Identifier | Example |
/// |---|---|---|
/// | Tab or sidebar item | `tab-<destination>` | `tab-communicate` |
/// | Root screen of a destination | `screen-<destination>` | `screen-communicate` |
///
/// `<destination>` is one of `communicate`, `phrases`, `history`,
/// `personalize`, `settings`.
public enum ShellAccessibilityID {
  /// Prefix of tab and sidebar item identifiers.
  public static let tabPrefix = "tab-"

  /// Prefix of root screen identifiers.
  public static let screenPrefix = "screen-"

  /// Identifier of the tab or sidebar item of `destination`.
  public static func tab(_ destination: AppDestination) -> String {
    tabPrefix + destination.rawValue
  }

  /// Identifier of the root screen of `destination`.
  public static func screen(_ destination: AppDestination) -> String {
    screenPrefix + destination.rawValue
  }
}
