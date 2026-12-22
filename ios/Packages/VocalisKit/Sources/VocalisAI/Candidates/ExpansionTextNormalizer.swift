import Foundation

/// Text helpers shared by the expansion candidate parser and ranker (V4-T04).
///
/// Everything here is deterministic and locale-independent: no dates, no
/// identifiers and no locale-sensitive case mapping. The helpers only
/// normalize text for validation and comparison; the parser keeps the model's
/// words and punctuation.
enum ExpansionTextNormalizer {
  /// Collapses `text` into one trimmed, space-separated line.
  ///
  /// Control and format characters (including newlines and bidirectional
  /// overrides) become spaces and whitespace runs collapse to one space.
  static func singleLine(_ text: String) -> String {
    var scalars: [String] = []
    for scalar in text.unicodeScalars {
      switch scalar.properties.generalCategory {
      case .control, .format, .lineSeparator, .paragraphSeparator:
        scalars.append(" ")
      default:
        scalars.append(String(scalar))
      }
    }
    return scalars.joined()
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
  }

  /// Case-insensitive key used for exact deduplication.
  static func deduplicationKey(_ text: String) -> String {
    singleLine(text).lowercased()
  }

  /// Set of lowercase word tokens of `text`.
  ///
  /// A token is a maximal run of letters and numbers. Punctuation, symbols,
  /// emoji and whitespace separate tokens and are not kept.
  static func tokens(in text: String) -> Set<String> {
    var tokens: Set<String> = []
    var current = ""
    for character in text.lowercased() {
      if character.isLetter || character.isNumber {
        current.append(character)
      } else if !current.isEmpty {
        tokens.insert(current)
        current.removeAll(keepingCapacity: true)
      }
    }
    if !current.isEmpty {
      tokens.insert(current)
    }
    return tokens
  }

  /// Jaccard similarity of two token sets, from 0 to 1.
  ///
  /// Two empty sets are identical (1); one empty set is disjoint from a
  /// non-empty one (0).
  static func similarity(between first: Set<String>, and second: Set<String>) -> Double {
    if first.isEmpty && second.isEmpty {
      return 1
    }
    let union = first.union(second)
    guard !union.isEmpty else {
      return 1
    }
    return Double(first.intersection(second).count) / Double(union.count)
  }
}
