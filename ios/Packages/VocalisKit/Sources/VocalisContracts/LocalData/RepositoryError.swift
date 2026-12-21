import Foundation

/// Every failure a local data repository reports (NFR-014, NFR-046).
///
/// Cases carry IDs and versions only, never user text, so an error can be
/// logged or shown as an error code without leaking content (NFR-023).
/// Concrete store errors (SwiftData, SQLite, file system) are mapped to these
/// cases inside the persistence target and never cross the contract.
///
/// A call that throws changes nothing: writes are atomic.
public enum RepositoryError: Error, Sendable, Hashable {
  /// Text is empty or only whitespace and newlines. Nothing was written.
  case emptyText

  /// Text is longer than `limit` characters (grapheme clusters). Nothing was
  /// written. See ``ContentLimits``.
  case textTooLong(limit: Int)

  /// A phrase tag is empty or only whitespace and newlines. Nothing was
  /// written.
  case emptyTag

  /// No phrase or history entry has this ID.
  case notFound(id: UUID)

  /// The undo token was already used, was issued by another repository
  /// instance, or outlived the session that issued it.
  case undoUnavailable

  /// The store was written by a newer app version than this one supports.
  /// The store is left untouched; the user needs an app update.
  case schemaTooNew(stored: DataSchemaVersion, supported: DataSchemaVersion)

  /// Migrating the store forward failed. The store is left at `from`, with no
  /// data lost, and the app can retry (V2-T03).
  case migrationFailed(from: DataSchemaVersion, to: DataSchemaVersion)

  /// The store or its version stamp cannot be read. Nothing was overwritten.
  case storeCorrupted

  /// Any other read or write failure. Nothing was partially written.
  case storageFailure
}

/// Input limits every repository enforces with the same rule.
///
/// Repositories store accepted text exactly as given, including surrounding
/// whitespace: they never trim, fold case or otherwise alter user-authored
/// text (FR-099). They only reject it.
public enum ContentLimits {
  /// Longest phrase or history text, in characters (grapheme clusters).
  public static let maximumTextLength = 1_000

  /// Longest profile display name, in characters (grapheme clusters).
  public static let maximumDisplayNameLength = 100

  /// Checks `text` against the shared rule.
  ///
  /// - Throws: ``RepositoryError/emptyText`` when `text` is empty or only
  ///   whitespace and newlines; ``RepositoryError/textTooLong(limit:)`` when it
  ///   has more than `maximumLength` characters.
  public static func validate(
    _ text: String,
    maximumLength: Int = maximumTextLength
  ) throws(RepositoryError) {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw .emptyText
    }
    guard text.count <= maximumLength else {
      throw .textTooLong(limit: maximumLength)
    }
  }
}
