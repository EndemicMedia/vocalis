import Foundation
import Observation
import VocalisContracts

/// View model of the history screen (V2-T09, FR-063 to FR-066).
///
/// Depends only on the frozen ``HistoryRepository`` and
/// ``SettingsRepository`` protocols: no concrete persistence type crosses
/// into `VocalisFeatures`. Entries come from the repository newest first
/// (``HistoryEntry/precedesInList(_:_:)`` order) and search goes through
/// ``SearchQuery``, so it is trimmed and case-, diacritic- and
/// width-insensitive exactly as the repository rules prescribe (FR-064,
/// FR-069).
///
/// While history is off the screen keeps the entries recorded before the
/// switch was turned off visible and deletable, as the contract requires,
/// and explains that nothing new is stored (FR-066). Mutations reload
/// through the repository, so the screen always shows a repository snapshot.
/// Failures are exposed as a content-free ``RepositoryError``; no utterance
/// text reaches errors or logs (NFR-023).
@MainActor
@Observable
public final class HistoryViewModel {
  /// History storage the screen reads and deletes through. Protocol only.
  public let historyRepository: any HistoryRepository

  /// Settings storage that holds the history switch. Protocol only, and the
  /// same store the history repository reads the switch from.
  public let settingsRepository: any SettingsRepository

  /// Entries matching ``searchText``, newest first.
  public private(set) var entries: [HistoryEntry] = []

  /// Current search text, exactly as typed. ``SearchQuery`` trims it.
  public var searchText: String = ""

  /// Whether utterances are recorded in history (FR-066).
  public private(set) var isHistoryEnabled = true

  /// Whether a repository load is in flight.
  public private(set) var isLoading = false

  /// Whether the initial load finished at least once.
  public private(set) var hasLoaded = false

  /// Last repository failure, content-free. `nil` after a successful call.
  public private(set) var error: RepositoryError?

  /// Entry waiting for delete confirmation, if any.
  public private(set) var entryPendingDeletion: HistoryEntry?

  /// Whether the clear-all confirmation is shown.
  public private(set) var isConfirmingClearAll = false

  /// Token of the newest load. A load only applies its result while it is
  /// still the newest, so a slow older search cannot overwrite a newer one.
  private var loadGeneration = 0

  /// Creates the view model.
  public init(
    historyRepository: any HistoryRepository,
    settingsRepository: any SettingsRepository
  ) {
    self.historyRepository = historyRepository
    self.settingsRepository = settingsRepository
  }

  // MARK: Derived list state

  /// The trimmed search query matching ``entries`` right now.
  public var searchQuery: SearchQuery {
    SearchQuery(searchText)
  }

  /// Whether the current search has non-empty text.
  public var isSearching: Bool {
    !searchQuery.isEmpty
  }

  /// Whether history is off: new utterances are not stored (FR-066).
  public var showsDisabledBanner: Bool {
    hasLoaded && error == nil && !isHistoryEnabled
  }

  /// Whether the disabled state replaces the list: history is off and no
  /// entry is stored. Entries recorded earlier keep the list visible.
  public var showsDisabledState: Bool {
    hasLoaded && !isLoading && error == nil && !isHistoryEnabled && entries.isEmpty
  }

  /// Whether history is on, not searching, and empty after a successful load.
  public var showsEmptyState: Bool {
    hasLoaded && !isLoading && error == nil && isHistoryEnabled && !isSearching && entries.isEmpty
  }

  /// Whether a search returned nothing after a successful load.
  public var showsNoResultsState: Bool {
    hasLoaded && !isLoading && error == nil && isHistoryEnabled && isSearching && entries.isEmpty
  }

  // MARK: Loading and search

  /// Loads the history switch and the entries matching the current search.
  ///
  /// Every call takes a new generation token and applies its result only
  /// while it is still the newest call, so an older, slower load never
  /// overwrites a newer one. ``hasLoaded`` is set only by a successful load,
  /// so empty states never claim history is empty after a failure.
  public func load() async {
    loadGeneration += 1
    let generation = loadGeneration
    isLoading = true
    do {
      let settings = try await settingsRepository.settings()
      let loaded = try await historyRepository.historyEntries(
        matching: HistoryFilter(query: searchQuery))
      guard generation == loadGeneration, !Task.isCancelled else { return }
      isHistoryEnabled = settings.isHistoryEnabled
      entries = loaded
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

  /// Clears the search text and reloads every entry.
  public func clearSearch() async {
    await search("")
  }

  // MARK: Delete

  /// Asks to delete `entry`: the screen shows confirmation first.
  public func requestDelete(_ entry: HistoryEntry) {
    entryPendingDeletion = entry
  }

  /// Cancels a pending deletion.
  public func cancelDelete() {
    entryPendingDeletion = nil
  }

  /// Deletes the entry with `id` and reloads.
  ///
  /// Clears any pending confirmation for that entry. On failure returns
  /// `false`, sets ``error`` and keeps the entry.
  @discardableResult
  public func deleteEntry(id: UUID) async -> Bool {
    do {
      try await historyRepository.deleteHistoryEntry(id: id)
      if entryPendingDeletion?.id == id {
        entryPendingDeletion = nil
      }
      error = nil
      await load()
      return true
    } catch let repositoryError {
      error = repositoryError
      if entryPendingDeletion?.id == id {
        entryPendingDeletion = nil
      }
      return false
    }
  }

  /// Deletes ``entryPendingDeletion`` after the confirmation.
  @discardableResult
  public func confirmPendingDeletion() async -> Bool {
    guard let entry = entryPendingDeletion else {
      return false
    }
    return await deleteEntry(id: entry.id)
  }

  // MARK: Clear all

  /// Asks to clear every entry: the screen shows confirmation first.
  public func requestClearAll() {
    isConfirmingClearAll = true
  }

  /// Cancels the clear-all confirmation.
  public func cancelClearAll() {
    isConfirmingClearAll = false
  }

  /// Deletes every entry after the confirmation and reloads.
  ///
  /// Clearing empty history succeeds, as the contract requires. On failure
  /// returns `false` and sets ``error``.
  @discardableResult
  public func clearAll() async -> Bool {
    do {
      try await historyRepository.clearHistory()
      isConfirmingClearAll = false
      error = nil
      await load()
      return true
    } catch let repositoryError {
      error = repositoryError
      isConfirmingClearAll = false
      return false
    }
  }

  /// Clears the current error.
  public func clearError() {
    error = nil
  }
}
