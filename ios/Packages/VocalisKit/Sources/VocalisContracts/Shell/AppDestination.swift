/// Top-level destinations of the app shell (`06-ux-accessibility.md`, section 2).
///
/// Declaration order is display order in the tab bar and the sidebar, and
/// `allCases` keeps it. Raw values are stable identifiers: scene state
/// restoration stores them, and the design system derives accessibility
/// identifiers from them (for example `tab-communicate`, V1-T06). Never rename
/// a raw value. A new destination is a contract change (A0 only).
public enum AppDestination: String, Sendable, CaseIterable, Identifiable {
  /// Main input, listening, candidates and spoken output.
  case communicate

  /// Favorites, phrase bank and categories.
  case phrases

  /// Recent utterances, search, delete and save as phrase.
  case history

  /// Styles, vocabulary and context presets. Placeholder until V5.
  case personalize

  /// Models, offline readiness, privacy, accessibility, language, app lock,
  /// export, import and about.
  case settings

  /// The raw value, which is stable across releases.
  public var id: String {
    rawValue
  }

  /// Destination the shell shows at launch and returns to with
  /// ``ShellViewModel/goHome()``. The main communication surface is always
  /// reachable.
  public static let home: AppDestination = .communicate
}
