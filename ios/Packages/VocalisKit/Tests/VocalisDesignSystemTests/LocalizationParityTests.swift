import Foundation
import Testing

/// Every string table carries the same keys and format specifiers in every
/// language. The tables are read from the sources, because they belong to
/// three different bundles.
@Suite("Localization parity")
struct LocalizationParityTests {
  struct Table: Sendable, CustomTestStringConvertible {
    let name: String
    let folder: String
    let languages: [String]

    var testDescription: String { name }
  }

  private static let designSystem = "Packages/VocalisKit/Sources/VocalisDesignSystem/Resources"
  private static let exportImport = "Packages/VocalisKit/Sources/VocalisExportImport/Resources"
  private static let app = "Vocalis/Resources"

  private static let allLanguages = ["en", "pt-BR", "it", "es", "fr", "de"]
  /// Portuguese of these tables is written in code.
  private static let languagesBesidesPortuguese = allLanguages.filter { $0 != "pt-BR" }

  static let tables = [
    Table(name: "Localizable", folder: designSystem, languages: allLanguages),
    Table(name: "Settings", folder: designSystem, languages: allLanguages),
    Table(name: "Inline", folder: designSystem, languages: languagesBesidesPortuguese),
    Table(name: "ConversationExport", folder: exportImport, languages: languagesBesidesPortuguese),
    Table(name: "InfoPlist", folder: app, languages: allLanguages),
  ]

  @Test(arguments: tables)
  func everyLanguageMatchesEnglish(table: Table) throws {
    let english = try entries(of: table, language: "en")
    for language in table.languages {
      let translated = try entries(of: table, language: language)
      #expect(Set(translated.keys) == Set(english.keys), "\(language) keys differ")
      for (key, text) in translated {
        #expect(!text.isEmpty, "\(language) has empty \(key)")
        #expect(
          specifiers(in: text) == specifiers(in: english[key] ?? ""),
          "\(language) format specifiers differ for \(key)")
      }
    }
  }

  private func entries(of table: Table, language: String) throws -> [String: String] {
    // This file is five path components below `ios/`.
    let ios = (0..<5).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
    let file = ios.appending(path: "\(table.folder)/\(language).lproj/\(table.name).strings")
    return try #require(
      NSDictionary(contentsOf: file) as? [String: String], "cannot read \(file.path)")
  }

  /// Specifiers as "position conversion", so a translation may reorder them
  /// with positional forms such as `%2$@`.
  private func specifiers(in text: String) -> [String] {
    let pattern = /%%|%(?:(\d+)\$)?((?:\.\d+)?(?:ld|d|f|@))/
    var next = 0
    return text.matches(of: pattern).map { match in
      guard let conversion = match.2 else { return "%%" }
      next += 1
      return "\(match.1.map(String.init) ?? String(next)) \(conversion)"
    }.sorted()
  }
}
