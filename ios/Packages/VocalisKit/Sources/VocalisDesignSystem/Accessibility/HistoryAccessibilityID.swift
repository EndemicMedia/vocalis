import Foundation
import VocalisContracts

/// Stable accessibility identifiers of the history screen, its row actions
/// and its settings (V2-T09, row actions since V3-T09).
///
/// UI tests (E2E-02b) find history controls through these values, so they
/// never change after the V2 freeze of this screen. Row identifiers carry
/// the history entry ID (`uuidString`), so a row and its actions are unique
/// and stable across reloads and deletions.
public enum HistoryAccessibilityID {
  /// History settings section.
  public static let settingsSection = "settings-history-section"

  /// History-storage toggle in settings.
  public static let settingsToggle = "settings-history-toggle"

  /// Explanation text under the settings toggle.
  public static let settingsExplanation = "settings-history-explanation"

  /// Action that deletes entries stored before history was turned off.
  public static let settingsDeleteExisting = "settings-history-delete"

  /// Confirm action of the delete-existing dialog.
  public static let settingsDeleteExistingConfirm = "settings-history-delete-confirm"

  /// Search field of the history screen.
  public static let search = "history-search"

  /// Clear-search action of the search field.
  public static let searchClear = "history-search-clear"

  /// History list.
  public static let list = "history-list"

  /// Loading state.
  public static let loadingState = "history-loading"

  /// Empty state, shown when history is on and has no entries.
  public static let emptyState = "history-empty"

  /// No-search-results state.
  public static let noResultsState = "history-no-results"

  /// Disabled state, shown when history is off and no entries are stored.
  public static let disabledState = "history-disabled"

  /// Banner above entries recorded before history was turned off.
  public static let disabledBanner = "history-disabled-banner"

  /// Error banner of the list or screen.
  public static let errorState = "history-error"

  /// Clear-all action of the history screen.
  public static let clearAction = "history-clear"

  /// Confirm action of the clear-all dialog.
  public static let clearConfirm = "history-clear-confirm"

  /// Confirm action of the single-entry delete dialog.
  public static let deleteConfirm = "history-delete-confirm"

  /// Feedback shown after an utterance was saved as a phrase (V3-T09).
  public static let savedFeedback = "history-saved-feedback"

  /// Dismiss action of the saved feedback.
  public static let dismissFeedback = "history-feedback-dismiss"

  /// Inline error shown when a history entry could not be spoken (V3-T09).
  public static let speakErrorState = "history-speak-error"

  /// Dismiss action of the speak error.
  public static let dismissSpeakError = "history-speak-error-dismiss"

  /// Container of the history row with `id`.
  public static func row(id: UUID) -> String {
    "history-row-\(id.uuidString)"
  }

  /// Delete action of the history row with `id`.
  public static func delete(id: UUID) -> String {
    "history-row-\(id.uuidString)-delete"
  }

  /// Speak action of the history row with `id`.
  public static func speak(id: UUID) -> String {
    "history-row-\(id.uuidString)-speak"
  }

  /// Save-as-phrase action of the history row with `id`.
  public static func savePhrase(id: UUID) -> String {
    "history-row-\(id.uuidString)-save-phrase"
  }

  /// Speaking status of the history row with `id`.
  public static func speaking(id: UUID) -> String {
    "history-row-\(id.uuidString)-speaking"
  }

  /// Container of the history row with `entry`.
  public static func row(entry: HistoryEntry) -> String {
    row(id: entry.id)
  }

  /// Delete action of the history row with `entry`.
  public static func delete(entry: HistoryEntry) -> String {
    delete(id: entry.id)
  }

  /// Speak action of the history row with `entry`.
  public static func speak(entry: HistoryEntry) -> String {
    speak(id: entry.id)
  }

  /// Save-as-phrase action of the history row with `entry`.
  public static func savePhrase(entry: HistoryEntry) -> String {
    savePhrase(id: entry.id)
  }

  /// Speaking status of the history row with `entry`.
  public static func speaking(entry: HistoryEntry) -> String {
    speaking(id: entry.id)
  }
}
