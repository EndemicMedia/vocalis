import Foundation
import VocalisContracts

/// Localized strings of the history screen, its row actions and the history
/// settings (V2-T09, row actions since V3-T09).
///
/// Wraps ``ShellStrings`` so the history UI reads the same string table as
/// the shell. Keys follow `history.<area>.<name>[.<part>]` or
/// `settings.history.<area>.<name>` and are listed in
/// ``HistoryStringKey/all``; ``ShellStringKey/all`` includes them, so the
/// key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
public struct HistoryStrings: Sendable {
  private let shell: ShellStrings

  /// Creates a history string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  /// Creates a history string source for `localeIdentifier`, for example
  /// `pt-BR`. `nil` follows the system's preferred languages.
  public init(localeIdentifier: String?) {
    self.shell = ShellStrings(localeIdentifier: localeIdentifier)
  }

  /// Text for `key` through the shell string table.
  public func string(_ key: String) -> String {
    shell.string(key)
  }

  /// Whether the selected locale has a translation for `key`.
  public func hasTranslation(for key: String) -> Bool {
    shell.hasTranslation(for: key)
  }

  // MARK: Screen and list

  /// Title of the history screen, from the shell string table.
  public var screenTitle: String { shell.screenTitle(for: .history) }

  /// Accessibility label and prompt of the history search field.
  public var searchLabel: String { string(HistoryStringKey.searchLabel) }

  /// Accessibility hint of the search field.
  public var searchHint: String { string(HistoryStringKey.searchHint) }

  /// Clear-search action label.
  public var searchClearAction: String { string(HistoryStringKey.searchClear) }

  /// Accessibility label of the history list.
  public var listLabel: String { string(HistoryStringKey.listLabel) }

  /// Label announced while history loads.
  public var loadingLabel: String { string(HistoryStringKey.loadingLabel) }

  /// Title of the empty state, shown when history is on and has no entries.
  public var emptyTitle: String { string(HistoryStringKey.emptyTitle) }

  /// Body of the empty state.
  public var emptyBody: String { string(HistoryStringKey.emptyBody) }

  /// Title of the no-search-results state.
  public var noResultsTitle: String { string(HistoryStringKey.noResultsTitle) }

  /// Body of the no-search-results state.
  public var noResultsBody: String { string(HistoryStringKey.noResultsBody) }

  /// Title of the disabled state, shown when history is off and no entries
  /// are stored.
  public var disabledTitle: String { string(HistoryStringKey.disabledTitle) }

  /// Body of the disabled state, explaining that nothing is stored.
  public var disabledBody: String { string(HistoryStringKey.disabledBody) }

  /// Banner above entries that were recorded before history was turned off.
  public var disabledBanner: String { string(HistoryStringKey.disabledBanner) }

  // MARK: Row actions

  /// Delete action of a history row.
  public var deleteAction: String { string(HistoryStringKey.rowDelete) }

  /// Hint of the delete action.
  public var deleteHint: String { string(HistoryStringKey.rowDeleteHint) }

  /// Speak-again action of a history row (V3-T09).
  public var speakAction: String { string(HistoryStringKey.rowSpeak) }

  /// Hint of the speak-again action.
  public var speakHint: String { string(HistoryStringKey.rowSpeakHint) }

  /// Visible status while an entry is spoken.
  public var speakingLabel: String { string(HistoryStringKey.rowSpeaking) }

  /// Save-as-phrase action of a history row.
  public var savePhraseAction: String { string(HistoryStringKey.rowSavePhrase) }

  /// Hint of the save-as-phrase action.
  public var savePhraseHint: String { string(HistoryStringKey.rowSavePhraseHint) }

  /// Feedback shown after an entry was saved as a phrase.
  public var savedFeedback: String { string(HistoryStringKey.savedFeedback) }

  /// Dismiss action of a feedback or error banner.
  public var dismissAction: String { string(HistoryStringKey.dismissAction) }

  /// Content-free text for a speech failure. No utterance text is included
  /// (NFR-023).
  public var speakErrorText: String { string(HistoryStringKey.speakError) }

  /// Display name of an utterance source.
  public func sourceLabel(for source: UtteranceSource) -> String {
    switch source {
    case .text:
      return string(HistoryStringKey.sourceText)
    case .speech:
      return string(HistoryStringKey.sourceSpeech)
    case .phraseBank:
      return string(HistoryStringKey.sourcePhraseBank)
    case .imported:
      return string(HistoryStringKey.sourceImported)
    }
  }

  // MARK: Delete and clear confirmations

  /// Title of the single-entry delete confirmation.
  public var deleteConfirmTitle: String { string(HistoryStringKey.deleteConfirmTitle) }

  /// Body of the single-entry delete confirmation.
  public var deleteConfirmBody: String { string(HistoryStringKey.deleteConfirmBody) }

  /// Confirm action of the single-entry delete confirmation.
  public var deleteConfirmAction: String { string(HistoryStringKey.deleteConfirmAction) }

  /// Clear-all action of the history screen.
  public var clearAction: String { string(HistoryStringKey.clearAction) }

  /// Hint of the clear-all action.
  public var clearHint: String { string(HistoryStringKey.clearHint) }

  /// Title of the clear-all confirmation.
  public var clearConfirmTitle: String { string(HistoryStringKey.clearConfirmTitle) }

  /// Body of the clear-all confirmation.
  public var clearConfirmBody: String { string(HistoryStringKey.clearConfirmBody) }

  /// Confirm action of the clear-all confirmation.
  public var clearConfirmAction: String { string(HistoryStringKey.clearConfirmAction) }

  /// Cancel action of every history confirmation.
  public var cancelAction: String { string(HistoryStringKey.cancelAction) }

  // MARK: Settings

  /// Title of the history section in settings.
  public var settingsSectionTitle: String { string(HistoryStringKey.settingsSectionTitle) }

  /// Label of the history-storage toggle.
  public var settingsToggleLabel: String { string(HistoryStringKey.settingsToggleLabel) }

  /// Hint of the history-storage toggle.
  public var settingsToggleHint: String { string(HistoryStringKey.settingsToggleHint) }

  /// Plain-language explanation shown while history is on.
  public var settingsExplanation: String { string(HistoryStringKey.settingsExplanation) }

  /// Plain-language explanation shown while history is off.
  public var settingsDisabledExplanation: String {
    string(HistoryStringKey.settingsDisabledExplanation)
  }

  /// Action that deletes every stored entry.
  public var settingsDeleteExistingAction: String {
    string(HistoryStringKey.settingsDeleteExistingAction)
  }

  /// Hint of the delete-existing action.
  public var settingsDeleteExistingHint: String {
    string(HistoryStringKey.settingsDeleteExistingHint)
  }

  /// Title of the delete-existing confirmation.
  public var settingsDeleteExistingConfirmTitle: String {
    string(HistoryStringKey.settingsDeleteExistingConfirmTitle)
  }

  /// Body of the delete-existing confirmation.
  public var settingsDeleteExistingConfirmBody: String {
    string(HistoryStringKey.settingsDeleteExistingConfirmBody)
  }

  /// Confirm action of the delete-existing confirmation.
  public var settingsDeleteExistingConfirmAction: String {
    string(HistoryStringKey.settingsDeleteExistingConfirmAction)
  }

  // MARK: Errors

  /// Content-free text for a repository error. No utterance text is
  /// included, so the text is safe to show and to log (NFR-023).
  public func errorText(for error: RepositoryError) -> String {
    switch error {
    case .emptyText:
      return string(HistoryStringKey.errorEmptyText)
    case .textTooLong:
      return string(HistoryStringKey.errorTextTooLong)
    case .emptyTag:
      return string(HistoryStringKey.errorEmptyTag)
    case .notFound:
      return string(HistoryStringKey.errorNotFound)
    case .undoUnavailable:
      return string(HistoryStringKey.errorUndoUnavailable)
    case .schemaTooNew, .migrationFailed, .storeCorrupted, .storageFailure:
      return string(HistoryStringKey.errorStorage)
    }
  }
}

/// Keys of the history string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell key-coverage test enforces that.
public enum HistoryStringKey {
  /// Search field label.
  public static let searchLabel = "history.search.label"
  /// Search field hint.
  public static let searchHint = "history.search.hint"
  /// Clear-search action.
  public static let searchClear = "history.search.clear"
  /// History list accessibility label.
  public static let listLabel = "history.list.label"
  /// Loading label.
  public static let loadingLabel = "history.loading.label"
  /// Empty state title.
  public static let emptyTitle = "history.empty.title"
  /// Empty state body.
  public static let emptyBody = "history.empty.body"
  /// No-results state title.
  public static let noResultsTitle = "history.noResults.title"
  /// No-results state body.
  public static let noResultsBody = "history.noResults.body"
  /// Disabled state title.
  public static let disabledTitle = "history.disabled.title"
  /// Disabled state body.
  public static let disabledBody = "history.disabled.body"
  /// Banner above entries recorded before history was turned off.
  public static let disabledBanner = "history.disabled.banner"
  /// Delete action of a row.
  public static let rowDelete = "history.row.delete"
  /// Delete action hint.
  public static let rowDeleteHint = "history.row.delete.hint"
  /// Speak-again action of a row.
  public static let rowSpeak = "history.row.speak"
  /// Speak-again action hint.
  public static let rowSpeakHint = "history.row.speak.hint"
  /// Visible status while an entry is spoken.
  public static let rowSpeaking = "history.row.speaking"
  /// Save-as-phrase action of a row.
  public static let rowSavePhrase = "history.row.savePhrase"
  /// Save-as-phrase action hint.
  public static let rowSavePhraseHint = "history.row.savePhrase.hint"
  /// Feedback after saving an entry as a phrase.
  public static let savedFeedback = "history.saved.feedback"
  /// Dismiss action of a feedback or error banner.
  public static let dismissAction = "history.feedback.dismiss"
  /// Content-free speech failure text.
  public static let speakError = "history.row.speak.error"
  /// Source name of a typed utterance.
  public static let sourceText = "history.source.text"
  /// Source name of a speech utterance.
  public static let sourceSpeech = "history.source.speech"
  /// Source name of a phrase-bank utterance.
  public static let sourcePhraseBank = "history.source.phraseBank"
  /// Source name of an imported utterance.
  public static let sourceImported = "history.source.imported"
  /// Single-entry delete confirmation title.
  public static let deleteConfirmTitle = "history.delete.confirm.title"
  /// Single-entry delete confirmation body.
  public static let deleteConfirmBody = "history.delete.confirm.body"
  /// Single-entry delete confirmation action.
  public static let deleteConfirmAction = "history.delete.confirm.action"
  /// Clear-all action.
  public static let clearAction = "history.clear.action"
  /// Clear-all action hint.
  public static let clearHint = "history.clear.hint"
  /// Clear-all confirmation title.
  public static let clearConfirmTitle = "history.clear.confirm.title"
  /// Clear-all confirmation body.
  public static let clearConfirmBody = "history.clear.confirm.body"
  /// Clear-all confirmation action.
  public static let clearConfirmAction = "history.clear.confirm.action"
  /// Cancel action of confirmations.
  public static let cancelAction = "history.cancel"
  /// History settings section title.
  public static let settingsSectionTitle = "settings.history.section.title"
  /// History-storage toggle label.
  public static let settingsToggleLabel = "settings.history.toggle.label"
  /// History-storage toggle hint.
  public static let settingsToggleHint = "settings.history.toggle.hint"
  /// Explanation while history is on.
  public static let settingsExplanation = "settings.history.explanation"
  /// Explanation while history is off.
  public static let settingsDisabledExplanation = "settings.history.disabled.explanation"
  /// Delete-existing action.
  public static let settingsDeleteExistingAction = "settings.history.deleteExisting.action"
  /// Delete-existing action hint.
  public static let settingsDeleteExistingHint = "settings.history.deleteExisting.hint"
  /// Delete-existing confirmation title.
  public static let settingsDeleteExistingConfirmTitle =
    "settings.history.deleteExisting.confirm.title"
  /// Delete-existing confirmation body.
  public static let settingsDeleteExistingConfirmBody =
    "settings.history.deleteExisting.confirm.body"
  /// Delete-existing confirmation action.
  public static let settingsDeleteExistingConfirmAction =
    "settings.history.deleteExisting.confirm.action"
  /// Error for empty text.
  public static let errorEmptyText = "history.error.emptyText"
  /// Error for text that is too long.
  public static let errorTextTooLong = "history.error.textTooLong"
  /// Error for an empty tag.
  public static let errorEmptyTag = "history.error.emptyTag"
  /// Error for a missing entry.
  public static let errorNotFound = "history.error.notFound"
  /// Error for an unavailable action.
  public static let errorUndoUnavailable = "history.error.unavailable"
  /// Error for storage failures.
  public static let errorStorage = "history.error.storage"

  /// Every history key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      searchLabel, searchHint, searchClear, listLabel, loadingLabel, emptyTitle, emptyBody,
      noResultsTitle, noResultsBody, disabledTitle, disabledBody, disabledBanner, rowDelete,
      rowDeleteHint, rowSpeak, rowSpeakHint, rowSpeaking, rowSavePhrase, rowSavePhraseHint,
      savedFeedback, dismissAction, speakError, sourceText, sourceSpeech, sourcePhraseBank,
      sourceImported, deleteConfirmTitle, deleteConfirmBody, deleteConfirmAction, clearAction,
      clearHint,
      clearConfirmTitle, clearConfirmBody, clearConfirmAction, cancelAction,
      settingsSectionTitle, settingsToggleLabel, settingsToggleHint, settingsExplanation,
      settingsDisabledExplanation, settingsDeleteExistingAction, settingsDeleteExistingHint,
      settingsDeleteExistingConfirmTitle, settingsDeleteExistingConfirmBody,
      settingsDeleteExistingConfirmAction, errorEmptyText, errorTextTooLong, errorEmptyTag,
      errorNotFound, errorUndoUnavailable, errorStorage,
    ] + HistoryBrowseStringKey.all
  }
}
