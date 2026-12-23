import Foundation

/// Utterance history storage (FR-063 to FR-066, FR-069; frozen in V2-T01).
///
/// Views and view models hold `any HistoryRepository` and never see the
/// store behind it.
///
/// Rules every conformer follows:
/// - **Atomic.** Each call applies completely or throws and changes nothing
///   (NFR-014). Concurrent calls are serialized; each one sees and leaves a
///   consistent store.
/// - **Verbatim.** Text is stored exactly as given (FR-099). Invalid input is
///   rejected with the errors of ``HistoryDraft/validate()``.
/// - **Ordered.** Lists come back newest first in
///   ``HistoryEntry/precedesInList(_:_:)`` order and filtered with
///   ``HistoryFilter/includes(_:)``.
/// - **Bounded.** At most ``historyRetentionLimit`` entries are kept.
/// - **Content-free errors and logs.** Errors are ``RepositoryError``; no
///   utterance text reaches logs (NFR-023).
///
/// History-disabled mode (FR-066):
/// - The switch is ``AppSettings/isHistoryEnabled`` from the
///   ``SettingsRepository`` of the same store. ``appendHistoryEntry(_:)``
///   reads it on every call; callers do not check it first.
/// - While it is off, an append validates the draft, then returns
///   ``HistoryAppendResult/historyDisabled`` and stores nothing: no row, no
///   content-free placeholder, no search index entry, no cache, no log line,
///   and no buffer that could surface later.
/// - Reading, deleting and clearing keep working while it is off, so entries
///   recorded before history was turned off stay visible and deletable.
///   Turning history off does not delete them; the settings flow offers
///   ``clearHistory()`` (`05-data-privacy-security.md`, section 7).
/// - Turning history back on records only later appends. Nothing from the
///   off period appears.
///
/// Requirement names are distinct from ``PhraseRepository`` and
/// ``SettingsRepository``, so one store type may conform to all three.
public protocol HistoryRepository: AppService {
  /// Most entries kept, 1 or greater. Appending beyond it drops the oldest
  /// entries in the same write. Production uses
  /// ``HistoryEntry/defaultRetentionLimit``.
  var historyRetentionLimit: Int { get }

  /// Entries that pass `filter`, newest first. No entries or no match
  /// returns `[]`.
  func historyEntries(matching filter: HistoryFilter) async throws(RepositoryError)
    -> [HistoryEntry]

  /// Records an utterance when history is on; stores nothing when it is off.
  ///
  /// The repository assigns a new ID. ``HistoryEntry/createdAt`` is
  /// ``HistoryDraft/spokenAt`` when the draft gives it, otherwise the append
  /// time; the entry is ordered by ``HistoryEntry/createdAt`` as usual.
  ///
  /// - Returns: ``HistoryAppendResult/recorded(_:)`` with the stored entry,
  ///   or ``HistoryAppendResult/historyDisabled``.
  /// - Throws: validation errors of ``HistoryDraft/validate()`` (checked
  ///   whether or not history is on), or a store error.
  @discardableResult
  func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
    -> HistoryAppendResult

  /// Deletes the entry with `id` and its derived search data (FR-065).
  ///
  /// - Throws: ``RepositoryError/notFound(id:)``.
  func deleteHistoryEntry(id: UUID) async throws(RepositoryError)

  /// Deletes every entry, and every conversation record of a store that
  /// also is a ``ConversationRepository``. Clearing empty history succeeds.
  func clearHistory() async throws(RepositoryError)
}

extension HistoryRepository {
  /// Every entry, newest first.
  public func allHistoryEntries() async throws(RepositoryError) -> [HistoryEntry] {
    try await historyEntries(matching: .all)
  }

  /// Entries whose text matches `text`, newest first (FR-069). See
  /// ``SearchQuery``.
  public func searchHistory(_ text: String) async throws(RepositoryError) -> [HistoryEntry] {
    try await historyEntries(matching: HistoryFilter(query: SearchQuery(text)))
  }
}
