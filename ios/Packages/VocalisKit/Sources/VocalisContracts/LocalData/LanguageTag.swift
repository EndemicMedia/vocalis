import Foundation

/// BCP 47 language tag of stored content, for example `en` or `pt-BR`.
///
/// Phrases, history entries and the profile carry one, so search filters,
/// seed data and text-to-speech can pick the right language. The raw value is
/// what stores and export bundles persist.
///
/// Creation canonicalizes letter case the BCP 47 way (language subtag lower
/// case, two-letter region upper case, four-letter script title case) and
/// turns `_` into `-`, so `pt_br`, `PT-br` and `pt-BR` are the same tag.
public struct LanguageTag: RawRepresentable, Hashable, Sendable, Codable,
  CustomStringConvertible
{
  /// Canonical tag, for example `pt-BR`.
  public let rawValue: String

  /// Creates a tag from `rawValue`, or returns `nil` when it is not one or
  /// more subtags of 1 to 8 ASCII letters or digits separated by `-` or `_`.
  public init?(rawValue: String) {
    let subtags = rawValue.replacingOccurrences(of: "_", with: "-")
      .split(separator: "-", omittingEmptySubsequences: false)
    guard subtags.allSatisfy(Self.isValidSubtag) else {
      return nil
    }
    self.rawValue = subtags.enumerated()
      .map { index, subtag in Self.canonicalCase(subtag, isFirst: index == 0) }
      .joined(separator: "-")
  }

  private init(canonical: String) {
    self.rawValue = canonical
  }

  /// English, `en`.
  public static let english = LanguageTag(canonical: "en")

  /// Brazilian Portuguese, `pt-BR`. First-class in the MVP (ADR-010).
  public static let brazilianPortuguese = LanguageTag(canonical: "pt-BR")

  /// Content languages of the MVP, in display order (ADR-010).
  public static let mvpLanguages: [LanguageTag] = [.english, .brazilianPortuguese]

  /// The raw value.
  public var description: String {
    rawValue
  }

  private static func isValidSubtag(_ subtag: Substring) -> Bool {
    (1...8).contains(subtag.count)
      && subtag.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
  }

  private static func canonicalCase(_ subtag: Substring, isFirst: Bool) -> String {
    if isFirst {
      return subtag.lowercased()
    }
    let isAlphabetic = subtag.allSatisfy(\.isLetter)
    switch subtag.count {
    case 2 where isAlphabetic:
      return subtag.uppercased()
    case 4 where isAlphabetic:
      return subtag.prefix(1).uppercased() + subtag.dropFirst().lowercased()
    default:
      return subtag.lowercased()
    }
  }
}
