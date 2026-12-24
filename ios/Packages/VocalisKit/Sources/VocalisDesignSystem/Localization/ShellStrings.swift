import Foundation
import VocalisContracts

/// Localized strings of the app shell (NFR-042).
///
/// Strings live in `Resources/<locale>.lproj/Localizable.strings` of this
/// target. English is the base language and the fallback. Adding a locale
/// means adding a `<locale>.lproj` folder with the same keys; no code changes.
///
/// Lookup never crashes and never returns an empty string: a key missing from
/// the requested locale falls back to English, and a key missing everywhere
/// returns the key itself, which is visible in the UI and caught by tests.
///
/// SwiftUI views can use ``string(_:)`` or `Text(LocalizedStringKey(key),
/// bundle: ShellStrings.resourceBundle)`. Both read the same table.
public struct ShellStrings: Sendable {
  /// Bundle that holds the shell string table.
  public static let resourceBundle: Bundle = .module

  /// Name of the strings table, `Localizable.strings`.
  public static let tableName = "Localizable"

  /// Language of the fallback table.
  public static let baseLocalization = "en"

  /// Table of the sentences written inline in code as English and Portuguese,
  /// keyed by the English text.
  public static let inlineTableName = "Inline"

  /// Strings in the user's preferred language, resolved by the system.
  public static let current = ShellStrings()

  private let primaryBundle: Bundle?
  private let baseBundle: Bundle?

  /// Creates a string source.
  ///
  /// - Parameters:
  ///   - bundle: Bundle that holds the string table. Defaults to this target's
  ///     resource bundle.
  ///   - localeIdentifier: Locale to use, for example `pt-BR`. `nil` follows
  ///     the system's preferred languages.
  public init(bundle: Bundle = ShellStrings.resourceBundle, localeIdentifier: String? = nil) {
    self.baseBundle = Self.lprojBundle(in: bundle, localeIdentifier: Self.baseLocalization)
    if let localeIdentifier {
      self.primaryBundle = Self.lprojBundle(in: bundle, localeIdentifier: localeIdentifier)
    } else {
      self.primaryBundle = bundle
    }
  }

  /// Text for `key` in the selected locale, falling back to English, then to
  /// the key itself.
  public func string(_ key: String) -> String {
    value(for: key) ?? key
  }

  /// Whether the selected locale, or the system's preferred language when no
  /// locale was given, has a translation for `key`. English fallback does not
  /// count.
  public func hasTranslation(for key: String) -> Bool {
    guard let text = lookup(key, in: primaryBundle) else {
      return false
    }
    return !text.isEmpty
  }

  /// Translation of an inline sentence from the `Inline` table, or `english`
  /// itself when the selected locale has none.
  public func translation(ofEnglish english: String) -> String {
    lookup(english, in: primaryBundle, table: Self.inlineTableName) ?? english
  }

  // MARK: Tabs and screens

  /// Tab and sidebar title of `destination`.
  public func tabTitle(for destination: AppDestination) -> String {
    string(ShellStringKey.tabTitle(destination))
  }

  /// Accessibility hint of the tab or sidebar item of `destination`.
  public func tabHint(for destination: AppDestination) -> String {
    string(ShellStringKey.tabHint(destination))
  }

  /// Title of the root screen of `destination`.
  public func screenTitle(for destination: AppDestination) -> String {
    string(ShellStringKey.screenTitle(destination))
  }

  /// Body text of the placeholder screen of `destination`.
  public func placeholderBody(for destination: AppDestination) -> String {
    string(ShellStringKey.placeholderBody(destination))
  }

  // MARK: Status

  /// Spoken and visible label of a status severity, shown next to its icon.
  public func severityLabel(for severity: StatusSeverity) -> String {
    string(ShellStringKey.severityLabel(severity))
  }

  /// Text of a status message, resolved from its ``StatusMessage/messageKey``.
  /// An unknown key falls back to the generic message of the same severity, so
  /// the banner never shows a raw key.
  public func message(for message: StatusMessage) -> String {
    value(for: message.messageKey) ?? string(ShellStringKey.genericMessage(message.severity))
  }

  // MARK: Private

  private func value(for key: String) -> String? {
    for candidate in [primaryBundle, baseBundle] {
      if let text = lookup(key, in: candidate), !text.isEmpty {
        return text
      }
    }
    return nil
  }

  private func lookup(_ key: String, in bundle: Bundle?, table: String = ShellStrings.tableName)
    -> String?
  {
    guard let bundle else {
      return nil
    }
    let marker = "\u{0}missing"
    let value = bundle.localizedString(forKey: key, value: marker, table: table)
    return value == marker ? nil : value
  }

  private static func lprojBundle(in bundle: Bundle, localeIdentifier: String) -> Bundle? {
    let normalized = localeIdentifier.replacingOccurrences(of: "_", with: "-")
    let language = normalized.split(separator: "-").first.map(String.init)
    let candidates = [normalized, language].compactMap { $0 }
    for candidate in candidates {
      if let path = bundle.path(forResource: candidate, ofType: "lproj"),
        let localized = Bundle(path: path)
      {
        return localized
      }
      let match = bundle.localizations.first {
        $0.caseInsensitiveCompare(candidate) == .orderedSame
      }
      if let match, let path = bundle.path(forResource: match, ofType: "lproj"),
        let localized = Bundle(path: path)
      {
        return localized
      }
    }
    if let language,
      let sibling = bundle.localizations.first(where: {
        $0.split(separator: "-").first.map(String.init)?.caseInsensitiveCompare(language)
          == .orderedSame
      }),
      let path = bundle.path(forResource: sibling, ofType: "lproj")
    {
      return Bundle(path: path)
    }
    return nil
  }
}

/// Keys of the shell string table.
///
/// Keys follow `shell.<area>.<name>[.<part>]`. Per-destination keys use
/// ``AppDestination/rawValue``, so a new destination needs new strings, and the
/// key-coverage test fails until they exist.
public enum ShellStringKey {
  /// Tab and sidebar title.
  public static func tabTitle(_ destination: AppDestination) -> String {
    "shell.tab.\(destination.rawValue)"
  }

  /// Tab and sidebar accessibility hint.
  public static func tabHint(_ destination: AppDestination) -> String {
    "shell.tab.\(destination.rawValue).hint"
  }

  /// Root screen title.
  public static func screenTitle(_ destination: AppDestination) -> String {
    "shell.screen.\(destination.rawValue).title"
  }

  /// Placeholder screen body.
  public static func placeholderBody(_ destination: AppDestination) -> String {
    "shell.screen.\(destination.rawValue).placeholder"
  }

  /// Severity label shown next to the status icon.
  public static func severityLabel(_ severity: StatusSeverity) -> String {
    "shell.status.severity.\(severity.rawValue)"
  }

  /// Generic status message of a severity.
  public static func genericMessage(_ severity: StatusSeverity) -> String {
    "shell.status.generic.\(severity.rawValue)"
  }

  /// Shared placeholder line, "Coming in a future version."
  public static let comingSoon = "shell.placeholder.comingSoon"

  /// Accessibility label of the navigation container.
  public static let navigationLabel = "shell.navigation.label"

  /// Status dismiss button title.
  public static let dismissAction = "shell.status.action.dismiss"

  /// Status dismiss button hint.
  public static let dismissHint = "shell.status.action.dismiss.hint"

  /// Status retry button title.
  public static let retryAction = "shell.status.action.retry"

  /// Status retry button hint.
  public static let retryHint = "shell.status.action.retry.hint"

  /// Generic "feature not available yet" status message.
  public static let unavailable = "shell.status.generic.unavailable"

  /// Every key the shell uses. Each must exist in every shipped locale.
  public static var all: [String] {
    var keys: [String] = []
    for destination in AppDestination.allCases {
      keys.append(tabTitle(destination))
      keys.append(tabHint(destination))
      keys.append(screenTitle(destination))
      keys.append(placeholderBody(destination))
    }
    for severity in StatusSeverity.allCases {
      keys.append(severityLabel(severity))
      keys.append(genericMessage(severity))
    }
    keys.append(contentsOf: [
      comingSoon, navigationLabel, dismissAction, dismissHint, retryAction, retryHint, unavailable,
    ])
    keys.append(contentsOf: PhrasesStringKey.all)
    keys.append(contentsOf: PhraseSpeakStringKey.all)
    keys.append(contentsOf: HistoryStringKey.all)
    keys.append(contentsOf: OutputCardStringKey.all)
    keys.append(contentsOf: TTSSettingsStringKey.all)
    keys.append(contentsOf: ExpansionStringKey.all)
    keys.append(contentsOf: CanvasStringKey.all)
    return keys
  }
}
