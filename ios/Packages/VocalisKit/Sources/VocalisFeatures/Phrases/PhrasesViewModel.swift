import Foundation
import Observation
import VocalisContracts

/// View model of the phrases screen (V2-T08, FR-047, FR-048).
///
/// Depends only on the frozen ``PhraseRepository`` protocol: no concrete
/// persistence type crosses into `VocalisFeatures`. The screen groups the
/// phrases the repository returns for the current ``PhraseFilter`` into a
/// favorites section and an other-phrases section, in repository list
/// order. Search goes through ``SearchQuery`` (trimmed, case- and
/// diacritic-insensitive over text and tags), so `voce` finds `Você` exactly
/// as the repository rules prescribe (FR-069).
///
/// Mutations reload through the repository, so the screen always shows a
/// repository snapshot and never edits a phrase locally. Text is stored
/// exactly as authored (FR-099): the view model never trims or rewrites it,
/// it only forwards validation errors from the repository. Failures are
/// exposed as a content-free ``RepositoryError``; no phrase text reaches
/// errors or logs (NFR-023).
@MainActor
@Observable
public final class PhrasesViewModel {
  /// Repository the screen reads and writes through. Protocol only.
  public let repository: any PhraseRepository

  /// Language preselected in the add form. The composition root passes the
  /// profile language; the default is English.
  public let defaultLanguage: LanguageTag

  /// Phrases matching ``searchText``, in repository list order.
  public private(set) var phrases: [PhraseItem] = []

  /// Current search text, exactly as typed. ``SearchQuery`` trims it.
  public var searchText: String = ""

  /// Whether a repository load is in flight.
  public private(set) var isLoading = false

  /// Whether the initial load finished at least once.
  public private(set) var hasLoaded = false

  /// Last repository failure, content-free. `nil` after a successful call.
  public private(set) var error: RepositoryError?

  /// Undo token of the most recent deletion, while undo is offered.
  ///
  /// Session-scoped by contract: dismissing the undo bar drops the token,
  /// which makes that deletion final. Deleting another phrase replaces the
  /// token, so only the latest deletion can be undone from this screen.
  public private(set) var pendingUndo: PhraseDeletion?

  /// Phrase waiting for delete confirmation, if any.
  public private(set) var phrasePendingDeletion: PhraseItem?

  /// Token of the newest load. A load only applies its result while it is
  /// still the newest, so a slow older search cannot overwrite a newer one.
  private var loadGeneration = 0

  /// Creates the view model.
  public init(
    repository: any PhraseRepository,
    defaultLanguage: LanguageTag = .english
  ) {
    self.repository = repository
    self.defaultLanguage = defaultLanguage
  }

  // MARK: Derived list state

  /// Favorite phrases among ``phrases``, in list order.
  public var favoritePhrases: [PhraseItem] {
    phrases.filter(\.isFavorite)
  }

  /// Phrases that are not favorites, in list order.
  public var otherPhrases: [PhraseItem] {
    phrases.filter { !$0.isFavorite }
  }

  /// The trimmed search query matching ``phrases`` right now.
  public var searchQuery: SearchQuery {
    SearchQuery(searchText)
  }

  /// Whether the current search has non-empty text.
  public var isSearching: Bool {
    !searchQuery.isEmpty
  }

  /// Whether the bank is empty: a successful load, not searching, no phrases.
  public var showsEmptyState: Bool {
    hasLoaded && !isLoading && error == nil && !isSearching && phrases.isEmpty
  }

  /// Whether a search returned nothing after a successful load.
  public var showsNoResultsState: Bool {
    hasLoaded && !isLoading && error == nil && isSearching && phrases.isEmpty
  }

  /// Whether the undo bar is shown.
  public var showsUndoBar: Bool {
    pendingUndo != nil
  }

  /// Phrase text of the pending undo, for the announcement. The undo bar
  /// itself shows the generic localized message; this is exposed so tests
  /// can assert which deletion would be restored.
  public var pendingUndoPhrase: PhraseItem? {
    pendingUndo?.phrase
  }

  // MARK: Loading and search

  /// Loads phrases matching the current search text.
  ///
  /// Every call takes a new generation token and applies its result only
  /// while it is still the newest call (checked after the repository
  /// returns), so an older, slower load never overwrites a newer one. A
  /// cancelled load (a superseded search task) drops its result too.
  /// ``hasLoaded`` is set only by a successful load, so empty states never
  /// claim the bank is empty after a failure.
  public func load() async {
    loadGeneration += 1
    let generation = loadGeneration
    isLoading = true
    do {
      let loaded = try await repository.phrases(matching: PhraseFilter(query: searchQuery))
      guard generation == loadGeneration, !Task.isCancelled else { return }
      phrases = loaded
      hasLoaded = true
      error = nil
      isLoading = false
    } catch let repositoryError {
      guard generation == loadGeneration, !Task.isCancelled else { return }
      error = repositoryError
      isLoading = false
    }
  }

  /// Sets the search text and reloads.
  public func search(_ text: String) async {
    searchText = text
    await load()
  }

  /// Clears the search text and reloads every phrase.
  public func clearSearch() async {
    await search("")
  }

  // MARK: Add and edit

  /// Adds a phrase with `content` and returns the stored snapshot.
  ///
  /// Reloads afterwards so a search filter that no longer matches hides
  /// the new phrase, as the repository prescribes. On failure returns
  /// `nil`, sets ``error`` and changes nothing.
  @discardableResult
  public func addPhrase(
    _ content: PhraseContent,
    isFavorite: Bool = false
  ) async -> PhraseItem? {
    do {
      let added = try await repository.addPhrase(
        content, source: .authored, isFavorite: isFavorite)
      error = nil
      await load()
      return added
    } catch let repositoryError {
      error = repositoryError
      return nil
    }
  }

  /// Adds a phrase from a form draft.
  @discardableResult
  public func addPhrase(from draft: PhraseFormDraft) async -> PhraseItem? {
    await addPhrase(draft.content, isFavorite: draft.isFavorite)
  }

  /// Replaces the content of the phrase with `id`, keeping its ID, source,
  /// favorite flag and creation time (contract rule).
  @discardableResult
  public func updatePhrase(id: UUID, with content: PhraseContent) async -> PhraseItem? {
    do {
      let updated = try await repository.updatePhrase(id: id, with: content)
      error = nil
      await load()
      return updated
    } catch let repositoryError {
      error = repositoryError
      return nil
    }
  }

  /// Replaces the content of `phrase` from a form draft.
  @discardableResult
  public func updatePhrase(_ phrase: PhraseItem, from draft: PhraseFormDraft) async
    -> PhraseItem?
  {
    await updatePhrase(id: phrase.id, with: draft.content)
  }

  // MARK: Favorite

  /// Sets the favorite flag of the phrase with `id` and reloads.
  @discardableResult
  public func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async -> PhraseItem? {
    do {
      let updated = try await repository.setFavorite(isFavorite, forPhraseID: id)
      error = nil
      await load()
      return updated
    } catch let repositoryError {
      error = repositoryError
      return nil
    }
  }

  /// Toggles the favorite flag of `phrase` and reloads.
  @discardableResult
  public func toggleFavorite(_ phrase: PhraseItem) async -> PhraseItem? {
    await setFavorite(!phrase.isFavorite, forPhraseID: phrase.id)
  }

  // MARK: Delete and undo

  /// Asks to delete `phrase`: the screen shows confirmation first.
  public func requestDelete(_ phrase: PhraseItem) {
    phrasePendingDeletion = phrase
  }

  /// Cancels a pending deletion.
  public func cancelDelete() {
    phrasePendingDeletion = nil
  }

  /// Deletes the phrase with `id`, stores its undo token and reloads.
  ///
  /// Clears any pending confirmation for that phrase. On failure returns
  /// `nil`, sets ``error`` and keeps the phrase.
  @discardableResult
  public func deletePhrase(id: UUID) async -> PhraseDeletion? {
    do {
      let deletion = try await repository.deletePhrase(id: id)
      pendingUndo = deletion
      if phrasePendingDeletion?.id == id {
        phrasePendingDeletion = nil
      }
      error = nil
      await load()
      return deletion
    } catch let repositoryError {
      error = repositoryError
      if phrasePendingDeletion?.id == id {
        phrasePendingDeletion = nil
      }
      return nil
    }
  }

  /// Deletes ``phrasePendingDeletion`` after the confirmation.
  @discardableResult
  public func confirmPendingDeletion() async -> PhraseDeletion? {
    guard let phrase = phrasePendingDeletion else {
      return nil
    }
    return await deletePhrase(id: phrase.id)
  }

  /// Restores the phrase of the pending undo token exactly as it was and
  /// reloads. The token works once; a second call does nothing.
  @discardableResult
  public func undoLastDeletion() async -> PhraseItem? {
    guard let deletion = pendingUndo else {
      return nil
    }
    do {
      let restored = try await repository.undoPhraseDeletion(deletion)
      pendingUndo = nil
      error = nil
      await load()
      return restored
    } catch let repositoryError {
      error = repositoryError
      // Only an unavailable token is dropped. A transient storage failure
      // keeps the undo offer so the user can retry undoing.
      if repositoryError == .undoUnavailable {
        pendingUndo = nil
      }
      return nil
    }
  }

  /// Drops the undo token, making the deletion final for this session.
  public func dismissUndo() {
    pendingUndo = nil
  }

  /// Clears the current error, for example when the form is reopened.
  public func clearError() {
    error = nil
  }
}
