import Foundation
import Observation
import VocalisContracts

/// View model of the history section in settings (V2-T09, FR-066).
///
/// Depends only on the frozen ``SettingsRepository`` and
/// ``HistoryRepository`` protocols. The toggle writes through
/// ``SettingsRepository/setHistoryEnabled(_:)``, the same switch the history
/// repository reads on every append, so turning it off stops new text from
/// being stored. Turning it off never deletes recorded entries; when entries
/// exist, ``offersDeleteStoredHistory`` lets the user delete them explicitly
/// (`05-data-privacy-security.md`, section 7).
///
/// Failures are exposed as a content-free ``RepositoryError``; no utterance
/// text reaches errors or logs (NFR-023).
@MainActor
@Observable
public final class HistorySettingsViewModel {
  /// Settings storage the toggle writes through. Protocol only.
  public let settingsRepository: any SettingsRepository

  /// History storage, read only to know whether entries exist to offer
  /// deletion for. Protocol only.
  public let historyRepository: any HistoryRepository

  /// Whether utterances are recorded in history (FR-066).
  public private(set) var isHistoryEnabled = true

  /// Whether any entry is stored, regardless of the current switch.
  public private(set) var hasStoredEntries = false

  /// Whether the initial load is in flight.
  public private(set) var isLoading = false

  /// Whether a toggle write is in flight.
  public private(set) var isSaving = false

  /// Whether the initial load finished at least once.
  public private(set) var hasLoaded = false

  /// Last repository failure, content-free. `nil` after a successful call.
  public private(set) var error: RepositoryError?

  /// Whether the delete-existing confirmation is shown.
  public private(set) var isConfirmingDeleteExisting = false

  /// Creates the view model.
  public init(
    settingsRepository: any SettingsRepository,
    historyRepository: any HistoryRepository
  ) {
    self.settingsRepository = settingsRepository
    self.historyRepository = historyRepository
  }

  /// Whether to offer deleting stored entries. Available whenever entries
  /// exist, on or off, so clearing history is possible from settings
  /// (`06-ux-accessibility.md`, section 3.9).
  public var offersDeleteStoredHistory: Bool {
    hasLoaded && hasStoredEntries
  }

  // MARK: Loading

  /// Loads the switch and whether any entry is stored.
  public func load() async {
    isLoading = true
    do {
      let settings = try await settingsRepository.settings()
      let entries = try await historyRepository.historyEntries(matching: .all)
      isHistoryEnabled = settings.isHistoryEnabled
      hasStoredEntries = !entries.isEmpty
      hasLoaded = true
      error = nil
    } catch let repositoryError {
      error = repositoryError
    }
    isLoading = false
  }

  // MARK: Toggle

  /// Writes the history switch through the settings repository.
  ///
  /// An unchanged value writes nothing, as the contract prescribes. Turning
  /// history off keeps stored entries; see ``offersDeleteExisting``. On
  /// failure returns `false`, sets ``error`` and keeps the previous value.
  @discardableResult
  public func setHistoryEnabled(_ isEnabled: Bool) async -> Bool {
    guard isEnabled != isHistoryEnabled else {
      return true
    }
    isSaving = true
    do {
      let settings = try await settingsRepository.setHistoryEnabled(isEnabled)
      isHistoryEnabled = settings.isHistoryEnabled
      error = nil
      await refreshStoredEntryState()
      isSaving = false
      return true
    } catch let repositoryError {
      error = repositoryError
      isSaving = false
      return false
    }
  }

  /// Re-reads whether any entry is stored. A failure is shown, not hidden.
  private func refreshStoredEntryState() async {
    do {
      let entries = try await historyRepository.historyEntries(matching: .all)
      hasStoredEntries = !entries.isEmpty
    } catch let repositoryError {
      error = repositoryError
    }
  }

  // MARK: Delete existing entries

  /// Asks to delete stored entries: the section shows confirmation first.
  public func requestDeleteExisting() {
    isConfirmingDeleteExisting = true
  }

  /// Cancels the delete-existing confirmation.
  public func cancelDeleteExisting() {
    isConfirmingDeleteExisting = false
  }

  /// Deletes every stored entry after the confirmation.
  ///
  /// On failure returns `false` and sets ``error``.
  @discardableResult
  public func deleteExistingHistory() async -> Bool {
    do {
      try await historyRepository.clearHistory()
      hasStoredEntries = false
      isConfirmingDeleteExisting = false
      error = nil
      return true
    } catch let repositoryError {
      error = repositoryError
      isConfirmingDeleteExisting = false
      return false
    }
  }

  /// Clears the current error.
  public func clearError() {
    error = nil
  }
}
