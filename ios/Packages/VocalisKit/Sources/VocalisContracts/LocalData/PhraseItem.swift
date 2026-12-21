import Foundation

/// Where a phrase bank item came from. Raw values are persisted and exported;
/// never rename them.
public enum PhraseSource: String, Sendable, Hashable, Codable, CaseIterable {
  /// Typed by the user in the phrase bank.
  case authored

  /// Starter phrase installed on first launch (V2-T05). Seeding never
  /// overwrites or re-adds a seeded phrase the user edited or deleted.
  case seeded

  /// Saved from a history entry or a spoken utterance (FR-067).
  case savedFromUtterance

  /// Brought in by a user-initiated import (V8).
  case imported
}

/// The user-editable part of a phrase: what the add and edit forms change.
///
/// Repositories store ``text`` and ``tags`` exactly as given (FR-099). Use
/// ``validate()`` to check a draft before saving; repositories apply the same
/// rule and throw the same errors.
public struct PhraseContent: Hashable, Sendable, Codable {
  /// Phrase text, as authored.
  public var text: String

  /// Language of ``text``.
  public var language: LanguageTag

  /// Free-form tags in display order, for example `greeting`. Search matches
  /// them like the text. Categories are expressed as tags.
  public var tags: [String]

  /// Creates content.
  public init(text: String, language: LanguageTag, tags: [String] = []) {
    self.text = text
    self.language = language
    self.tags = tags
  }

  /// Checks the shared input rule.
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)`` for ``text`` (see
  ///   ``ContentLimits/validate(_:maximumLength:)``);
  ///   ``RepositoryError/emptyTag`` when any tag is empty or only whitespace.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(text)
    let hasEmptyTag = tags.contains {
      $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    guard !hasEmptyTag else {
      throw .emptyTag
    }
  }
}

/// One phrase bank item as stored (FR-047, FR-048).
///
/// An immutable snapshot: change it through ``PhraseRepository``, which
/// returns the new snapshot. The repository assigns ``id``, ``createdAt`` and
/// ``updatedAt``.
public struct PhraseItem: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity, assigned on add and kept by edits and undo.
  public let id: UUID

  /// Phrase text, exactly as authored (FR-099).
  public let text: String

  /// Language of ``text``.
  public let language: LanguageTag

  /// Tags in display order.
  public let tags: [String]

  /// Whether the phrase is a favorite (FR-048).
  public let isFavorite: Bool

  /// Where the phrase came from. Edits keep it.
  public let source: PhraseSource

  /// When the phrase was added. Never changes, also not on undo; it fixes the
  /// phrase's position in the list.
  public let createdAt: Date

  /// When the text, language, tags or favorite flag last changed.
  public let updatedAt: Date

  /// Creates a snapshot. Repositories and fixtures use this; the UI receives
  /// snapshots from the repository instead.
  public init(
    id: UUID,
    text: String,
    language: LanguageTag,
    tags: [String] = [],
    isFavorite: Bool = false,
    source: PhraseSource = .authored,
    createdAt: Date,
    updatedAt: Date
  ) {
    self.id = id
    self.text = text
    self.language = language
    self.tags = tags
    self.isFavorite = isFavorite
    self.source = source
    self.createdAt = createdAt
    self.updatedAt = updatedAt
  }

  /// The editable part, for prefilling an edit form.
  public var content: PhraseContent {
    PhraseContent(text: text, language: language, tags: tags)
  }

  /// Whether ``text`` or any tag matches `query`.
  public func matches(_ query: SearchQuery) -> Bool {
    query.matches(any: [text] + tags)
  }

  /// List order of the phrase bank: oldest ``createdAt`` first, ties broken
  /// by ``id`` (`uuidString`, ascending).
  ///
  /// Edits and favorite changes never move a phrase, so the user's motor
  /// pattern stays stable, and undo puts a phrase back where it was. Seeds
  /// get increasing ``createdAt`` values to keep their curated order.
  public static func precedesInList(_ lhs: PhraseItem, _ rhs: PhraseItem) -> Bool {
    if lhs.createdAt != rhs.createdAt {
      return lhs.createdAt < rhs.createdAt
    }
    return lhs.id.uuidString < rhs.id.uuidString
  }
}

/// Which phrases a list or search returns.
public struct PhraseFilter: Hashable, Sendable {
  /// Text and tag search; ``SearchQuery/everything`` returns all.
  public var query: SearchQuery

  /// `true` returns favorites only.
  public var favoritesOnly: Bool

  /// Returns only phrases in this language; `nil` returns every language.
  public var language: LanguageTag?

  /// Creates a filter. The defaults return every phrase.
  public init(
    query: SearchQuery = .everything,
    favoritesOnly: Bool = false,
    language: LanguageTag? = nil
  ) {
    self.query = query
    self.favoritesOnly = favoritesOnly
    self.language = language
  }

  /// Every phrase.
  public static let all = PhraseFilter()

  /// Favorites only.
  public static let favorites = PhraseFilter(favoritesOnly: true)

  /// Whether `phrase` passes every condition of this filter.
  public func includes(_ phrase: PhraseItem) -> Bool {
    (!favoritesOnly || phrase.isFavorite)
      && (language.map { $0 == phrase.language } ?? true)
      && phrase.matches(query)
  }
}

/// Undo token for one phrase deletion (FR-068).
///
/// Session-scoped: only the repository instance that issued it accepts it,
/// once, and it never survives a relaunch. It is deliberately not `Codable`.
public struct PhraseDeletion: Identifiable, Hashable, Sendable {
  /// Identity of this token.
  public let id: UUID

  /// The phrase as it was just before deletion. Undo restores exactly this
  /// snapshot.
  public let phrase: PhraseItem

  /// Creates a token. Only repositories create tokens.
  public init(id: UUID, phrase: PhraseItem) {
    self.id = id
    self.phrase = phrase
  }
}
