import Foundation
import VocalisContracts

/// Stable accessibility identifiers of the phrases screen (V2-T08).
///
/// UI tests (E2E-02) find phrases controls through these values, so they
/// never change after the V2 freeze of this screen. Row identifiers carry
/// the phrase ID (`uuidString`), so a row and its actions are unique and
/// stable across reloads, edits and undo.
public enum PhrasesAccessibilityID {
  /// Search field of the phrases screen.
  public static let search = "phrases-search"

  /// Add action of the phrases screen.
  public static let add = "phrases-add"

  /// Phrase list.
  public static let list = "phrases-list"

  /// Favorites section of the list.
  public static let favoritesSection = "phrases-section-favorites"

  /// Other-phrases section of the list.
  public static let otherSection = "phrases-section-other"

  /// Empty state, shown when the bank has no phrases.
  public static let emptyState = "phrases-empty"

  /// Add action inside the empty state. Distinct from the toolbar action
  /// (``add``), which is always present, so identifiers stay unique.
  public static let emptyAdd = "phrases-empty-add"

  /// Clear-search action of the search field.
  public static let searchClear = "phrases-search-clear"

  /// No-search-results state.
  public static let noResultsState = "phrases-no-results"

  /// Loading state.
  public static let loadingState = "phrases-loading"

  /// Error banner of the list or screen.
  public static let errorState = "phrases-error"

  /// Error label inside the add/edit form. Distinct from ``errorState``
  /// so tests can tell which surface shows the error.
  public static let formErrorState = "phrases-form-error"

  /// Confirm action of the delete dialog.
  public static let deleteConfirm = "phrases-delete-confirm"

  /// Undo bar shown after a deletion.
  public static let undoBar = "phrases-undo-bar"

  /// Undo action of the undo bar.
  public static let undoAction = "phrases-undo-action"

  /// Dismiss action of the undo bar.
  public static let undoDismiss = "phrases-undo-dismiss"

  /// Add/edit form container.
  public static let form = "phrases-form"

  /// Phrase text field of the form.
  public static let formText = "phrases-form-text"

  /// Language picker of the form.
  public static let formLanguage = "phrases-form-language"

  /// Tags field of the form.
  public static let formTags = "phrases-form-tags"

  /// Favorite toggle of the form.
  public static let formFavorite = "phrases-form-favorite"

  /// Save action of the form.
  public static let formSave = "phrases-form-save"

  /// Cancel action of the form.
  public static let formCancel = "phrases-form-cancel"

  /// Container of the phrase-speak output card sheet (V3-T05).
  public static let speakSheet = "phrases-speak-sheet"

  /// Done action of the phrase-speak card.
  public static let speakDone = "phrases-speak-done"

  /// Voice availability notice of the phrase-speak card.
  public static let speakVoiceNotice = "phrases-speak-voice-notice"

  /// Error fallback of the phrase-speak card.
  public static let speakFallback = "phrases-speak-fallback"

  /// Retry action of the phrase-speak fallback.
  public static let speakRetry = "phrases-speak-retry"

  /// Container of the phrase row with `id`.
  public static func row(id: UUID) -> String {
    "phrases-row-\(id.uuidString)"
  }

  /// Speak action of the phrase row with `id`.
  public static func speak(id: UUID) -> String {
    "phrases-row-\(id.uuidString)-speak"
  }

  /// Favorite toggle of the phrase row with `id`.
  public static func favorite(id: UUID) -> String {
    "phrases-row-\(id.uuidString)-favorite"
  }

  /// Edit action of the phrase row with `id`.
  public static func edit(id: UUID) -> String {
    "phrases-row-\(id.uuidString)-edit"
  }

  /// Delete action of the phrase row with `id`.
  public static func delete(id: UUID) -> String {
    "phrases-row-\(id.uuidString)-delete"
  }

  /// Container of the phrase row with `phrase`.
  public static func row(phrase: PhraseItem) -> String {
    row(id: phrase.id)
  }

  /// Speak action of the phrase row with `phrase`.
  public static func speak(phrase: PhraseItem) -> String {
    speak(id: phrase.id)
  }

  /// Favorite toggle of the phrase row with `phrase`.
  public static func favorite(phrase: PhraseItem) -> String {
    favorite(id: phrase.id)
  }

  /// Edit action of the phrase row with `phrase`.
  public static func edit(phrase: PhraseItem) -> String {
    edit(id: phrase.id)
  }

  /// Delete action of the phrase row with `phrase`.
  public static func delete(phrase: PhraseItem) -> String {
    delete(id: phrase.id)
  }
}
