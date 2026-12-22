import Foundation
import VocalisContracts

/// Custom vocabulary and pronunciation hints (V5-T03, FR-049).
public enum VocabularyHints {
  /// Values for ``ExpansionContext/customVocabulary``. A hint is included only
  /// when term and hint fit the builder's per-term budget, so it is never cut.
  public static func promptTerms(
    from items: [VocabularyItem],
    language: LanguageTag,
    maximumCharacters: Int = ExpansionPromptBudget.defaultMaximumVocabularyTermCharacters
  ) -> [String] {
    let label =
      ExpansionPromptLanguage(language: language) == .brazilianPortuguese
      ? "soa como" : "sounds like"
    return items.map(\.content).filter { $0.language == language }.map { content in
      guard let hint = content.pronunciationHint else {
        return content.term
      }
      let combined = "\(content.term) (\(label) \(hint))"
      return combined.count <= maximumCharacters ? combined : content.term
    }
  }

  /// `text` as it should be handed to TTS: whole-word, case-insensitive terms
  /// replaced by their hint, in one pass with the longest term first. For
  /// speech only; never show or store the result (FR-099).
  public static func spokenText(
    _ text: String,
    using items: [VocabularyItem],
    language: LanguageTag
  ) -> String {
    var hints: [String: String] = [:]
    for content in items.map(\.content) where content.language == language {
      if let hint = content.pronunciationHint {
        hints[content.term.lowercased()] = hint
      }
    }
    guard !hints.isEmpty else {
      return text
    }
    let alternatives = hints.keys.sorted { ($0.count, $1) > ($1.count, $0) }
      .map(NSRegularExpression.escapedPattern(for:))
      .joined(separator: "|")
    let pattern = "(?<![\\p{L}\\p{N}])(?:\(alternatives))(?![\\p{L}\\p{N}])"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
      return text
    }
    var result = text
    let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
    for match in matches.reversed() {
      if let range = Range(match.range, in: result),
        let hint = hints[result[range].lowercased()]
      {
        result.replaceSubrange(range, with: hint)
      }
    }
    return result
  }
}
