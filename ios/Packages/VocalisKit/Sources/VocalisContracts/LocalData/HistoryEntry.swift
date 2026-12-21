import Foundation

/// How an utterance was produced. Raw values are persisted and exported;
/// never rename them. Later contract freezes (V3, V4, V6) add model and
/// candidate metadata next to it, not new meanings for these cases.
public enum UtteranceSource: String, Sendable, Hashable, Codable, CaseIterable {
  /// Typed text, spoken as typed or after expansion.
  case text

  /// Speech input (V6).
  case speech

  /// A phrase bank item spoken directly (V3).
  case phraseBank

  /// Brought in by a user-initiated import (V8).
  case imported
}

/// What a caller records in history. The repository assigns the ID and, unless
/// ``spokenAt`` is given, the time.
public struct HistoryDraft: Hashable, Sendable {
  /// Utterance text as output to the listener, stored exactly as given
  /// (FR-099).
  public var text: String

  /// Language of ``text``.
  public var language: LanguageTag

  /// How the utterance was produced.
  public var source: UtteranceSource

  /// When the utterance was spoken (V3-T01). When set, repositories record it
  /// as ``HistoryEntry/createdAt`` instead of the append time. `nil` (the
  /// default) keeps the V2 behavior: the repository stamps the time.
  public var spokenAt: Date?

  /// Creates a draft.
  public init(
    text: String,
    language: LanguageTag,
    source: UtteranceSource,
    spokenAt: Date? = nil
  ) {
    self.text = text
    self.language = language
    self.source = source
    self.spokenAt = spokenAt
  }

  /// Checks the shared input rule (``ContentLimits/validate(_:maximumLength:)``).
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(text)
  }
}

/// One recorded utterance (FR-063, FR-064).
///
/// An immutable snapshot. History entries are never edited: they are
/// appended, deleted one at a time, or cleared.
public struct HistoryEntry: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity, assigned on append.
  public let id: UUID

  /// Utterance text, exactly as output.
  public let text: String

  /// Language of ``text``.
  public let language: LanguageTag

  /// How the utterance was produced.
  public let source: UtteranceSource

  /// When the utterance was recorded (or spoken, when
  /// ``HistoryDraft/spokenAt`` supplied it). Orders the history list.
  public let createdAt: Date

  /// Creates a snapshot. Repositories and fixtures use this.
  public init(
    id: UUID,
    text: String,
    language: LanguageTag,
    source: UtteranceSource,
    createdAt: Date
  ) {
    self.id = id
    self.text = text
    self.language = language
    self.source = source
    self.createdAt = createdAt
  }

  /// Entries a repository keeps unless it documents another limit through
  /// ``HistoryRepository/historyRetentionLimit``. Appending beyond the limit
  /// drops the oldest entries in the same write (FR-063).
  public static let defaultRetentionLimit = 1_000

  /// Whether ``text`` matches `query`.
  public func matches(_ query: SearchQuery) -> Bool {
    query.matches(text)
  }

  /// List order of history: newest ``createdAt`` first, ties broken by
  /// ``id`` (`uuidString`, descending) (FR-064).
  public static func precedesInList(_ lhs: HistoryEntry, _ rhs: HistoryEntry) -> Bool {
    if lhs.createdAt != rhs.createdAt {
      return lhs.createdAt > rhs.createdAt
    }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}

/// Which history entries a list or search returns.
public struct HistoryFilter: Hashable, Sendable {
  /// Text search; ``SearchQuery/everything`` returns all.
  public var query: SearchQuery

  /// Creates a filter. The default returns every entry.
  public init(query: SearchQuery = .everything) {
    self.query = query
  }

  /// Every entry.
  public static let all = HistoryFilter()

  /// Whether `entry` passes this filter.
  public func includes(_ entry: HistoryEntry) -> Bool {
    entry.matches(query)
  }
}

/// Result of ``HistoryRepository/appendHistoryEntry(_:)``.
public enum HistoryAppendResult: Hashable, Sendable {
  /// History is on; this entry was stored.
  case recorded(HistoryEntry)

  /// History is off (FR-066). Nothing was stored, buffered or logged.
  case historyDisabled

  /// The stored entry, or `nil` when history is off.
  public var entry: HistoryEntry? {
    switch self {
    case .recorded(let entry):
      return entry
    case .historyDisabled:
      return nil
    }
  }
}
