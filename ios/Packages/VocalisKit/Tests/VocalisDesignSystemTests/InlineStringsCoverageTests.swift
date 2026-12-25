import Foundation
import Testing

/// Every sentence written inline in code has a line in each `Inline` table.
/// `LocalizationParityTests` only compares the tables with each other.
@Suite("Inline string coverage")
struct InlineStringsCoverageTests {
  private static let languages = ["en", "de", "es", "fr", "it"]

  /// This file is three path components below the package.
  private static let sources = (0..<3)
    .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
    .appending(path: "Sources")

  /// The English of `strings("…", "…")` and its siblings, and of
  /// `phrase("id", "…", "…")`.
  private func englishInCode() throws -> Set<String> {
    // swift-format-ignore
    let call =
      /(?:\b(?:self|strings|text|setupStrings|talkStrings)(?:\.format)?\(\s*|\bphrase\(\s*"[\w-]+",\s*)"((?:\\.|[^"\\\n])*)"\s*,\s*"/
    let folder = Self.sources.appending(path: "VocalisFeatures")
    let files = try #require(
      FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil))
    var found: Set<String> = []
    for case let file as URL in files where file.pathExtension == "swift" {
      for match in try String(contentsOf: file, encoding: .utf8).matches(of: call) {
        found.insert(
          String(match.1).replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\\\", with: "\\"))
      }
    }
    return found
  }

  @Test func everySentenceInCodeIsTranslated() throws {
    let english = try englishInCode()
    // Guards against a pattern that silently stops matching.
    #expect(english.count > 250)
    for language in Self.languages {
      let file = Self.sources.appending(
        path: "VocalisDesignSystem/Resources/\(language).lproj/Inline.strings")
      let table = try #require(NSDictionary(contentsOf: file) as? [String: String])
      let missing = english.subtracting(table.keys).sorted()
      #expect(missing.isEmpty, "\(language) lacks \(missing)")
    }
  }
}
