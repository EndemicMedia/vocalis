import Foundation

/// Phrase bank storage (FR-047, FR-048, FR-067, FR-068, FR-069; frozen in
/// V2-T01).
///
/// Views and view models hold `any PhraseRepository` and never see the store
/// behind it (SwiftData or SQLite in `VocalisPersistence`, an in-memory fake
/// in `VocalisTestSupport`).
///
/// Rules every conformer follows:
/// - **Atomic.** Each call applies completely or throws and changes nothing
///   (NFR-014). Concurrent calls are serialized; each one sees and leaves a
///   consistent store.
/// - **Verbatim.** Text and tags are stored exactly as given, never trimmed
///   or rewritten (FR-099). Invalid input is rejected with the errors of
///   ``PhraseContent/validate()``; validation runs before the ID lookup.
/// - **Ordered.** Lists come back in ``PhraseItem/precedesInList(_:_:)``
///   order and filtered with ``PhraseFilter/includes(_:)``, so every
///   conformer returns the same result for the same data.
/// - **Content-free errors and logs.** Errors are ``RepositoryError``; no
///   phrase text reaches logs (NFR-023).
/// - **Idempotent no-ops.** Saving unchanged content or setting the current
///   favorite value writes nothing and returns the stored snapshot unchanged,
///   with the same ``PhraseItem/updatedAt``.
///
/// Requirement names are distinct from ``HistoryRepository`` and
/// ``SettingsRepository``, so one store type may conform to all three.
public protocol PhraseRepository: AppService {
  /// Phrases that pass `filter`, in list order. An empty bank or no match
  /// returns `[]`.
  func phrases(matching filter: PhraseFilter) async throws(RepositoryError) -> [PhraseItem]

  /// Adds a phrase and returns it with a new ID and ``PhraseItem/createdAt``
  /// equal to ``PhraseItem/updatedAt``.
  ///
  /// - Throws: validation errors of ``PhraseContent/validate()``.
  @discardableResult
  func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem

  /// Replaces the text, language and tags of the phrase with `id`. Keeps its
  /// ID, source, favorite flag and ``PhraseItem/createdAt``; sets
  /// ``PhraseItem/updatedAt`` when the content changed.
  ///
  /// - Throws: validation errors of ``PhraseContent/validate()``, then
  ///   ``RepositoryError/notFound(id:)``.
  @discardableResult
  func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
    -> PhraseItem

  /// Marks the phrase with `id` as favorite or not (FR-048) and returns it.
  /// Sets ``PhraseItem/updatedAt`` when the flag changed.
  ///
  /// - Throws: ``RepositoryError/notFound(id:)``.
  @discardableResult
  func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
    -> PhraseItem

  /// Deletes the phrase with `id` from the store, including derived search
  /// data, and returns an undo token (FR-068).
  ///
  /// Ignoring the token makes the deletion final at the end of the session.
  ///
  /// - Throws: ``RepositoryError/notFound(id:)``.
  @discardableResult
  func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion

  /// Restores the phrase `deletion` removed, exactly as it was: same ID,
  /// content, favorite flag, source and timestamps, so it returns to its list
  /// position.
  ///
  /// A token works once, only on the repository instance that issued it, and
  /// only in the session that issued it. Tokens stay valid until used; the UI
  /// decides how long it offers undo. Several tokens may be pending at once.
  ///
  /// - Throws: ``RepositoryError/undoUnavailable`` for a used, foreign or
  ///   expired token.
  @discardableResult
  func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError)
    -> PhraseItem
}

extension PhraseRepository {
  /// Every phrase, in list order.
  public func allPhrases() async throws(RepositoryError) -> [PhraseItem] {
    try await phrases(matching: .all)
  }

  /// Phrases whose text or tags match `text` (FR-069). See ``SearchQuery``.
  public func searchPhrases(_ text: String) async throws(RepositoryError) -> [PhraseItem] {
    try await phrases(matching: PhraseFilter(query: SearchQuery(text)))
  }

  /// Favorite phrases, in list order (FR-048).
  public func favoritePhrases() async throws(RepositoryError) -> [PhraseItem] {
    try await phrases(matching: .favorites)
  }

  /// Adds a user-authored phrase that is not a favorite.
  @discardableResult
  public func addPhrase(_ content: PhraseContent) async throws(RepositoryError) -> PhraseItem {
    try await addPhrase(content, source: .authored, isFavorite: false)
  }

  /// Saves the text of a history entry as a new phrase with source
  /// ``PhraseSource/savedFromUtterance`` (FR-067). The entry stays in
  /// history.
  @discardableResult
  public func savePhrase(
    from entry: HistoryEntry,
    isFavorite: Bool = false
  ) async throws(RepositoryError) -> PhraseItem {
    try await addPhrase(
      PhraseContent(text: entry.text, language: entry.language),
      source: .savedFromUtterance,
      isFavorite: isFavorite
    )
  }

  /// Marks the phrase with `id` as a favorite.
  @discardableResult
  public func favoritePhrase(id: UUID) async throws(RepositoryError) -> PhraseItem {
    try await setFavorite(true, forPhraseID: id)
  }

  /// Removes the phrase with `id` from favorites.
  @discardableResult
  public func unfavoritePhrase(id: UUID) async throws(RepositoryError) -> PhraseItem {
    try await setFavorite(false, forPhraseID: id)
  }
}
