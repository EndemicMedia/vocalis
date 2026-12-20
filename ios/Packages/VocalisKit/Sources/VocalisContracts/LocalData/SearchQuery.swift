import Foundation

/// Text search shared by every phrase and history repository (FR-069).
///
/// One rule for all conformers, so the in-memory fakes and the persistent
/// repositories return the same matches. The query is trimmed of surrounding
/// whitespace and newlines. An empty query matches everything. Otherwise a
/// field matches when it contains the query, ignoring case, diacritics and
/// character width, so `voce` finds `Você` and `AGUA` finds `água`.
public struct SearchQuery: Hashable, Sendable {
  /// The trimmed query text.
  public let text: String

  /// Creates a query from user input. Surrounding whitespace is dropped.
  public init(_ text: String) {
    self.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// The empty query, which matches everything.
  public static let everything = SearchQuery("")

  /// `true` when the trimmed query is empty.
  public var isEmpty: Bool {
    text.isEmpty
  }

  /// Whether `field` matches this query.
  public func matches(_ field: String) -> Bool {
    guard !isEmpty else {
      return true
    }
    let options: String.CompareOptions = [
      .caseInsensitive, .diacriticInsensitive, .widthInsensitive,
    ]
    return field.range(of: text, options: options) != nil
  }

  /// Whether any of `fields` matches this query. An empty query matches even
  /// when `fields` is empty.
  public func matches(any fields: [String]) -> Bool {
    isEmpty || fields.contains { matches($0) }
  }
}
