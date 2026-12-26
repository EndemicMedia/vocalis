import Foundation
import VocalisContracts

/// Localized strings of the phrases screen (V2-T08).
///
/// Wraps ``ShellStrings`` so the phrases UI reads the same string table as
/// the shell. Keys follow `phrases.<area>.<name>[.<part>]` and are listed in
/// ``PhrasesStringKey/all``; ``ShellStringKey/all`` includes them, so the
/// key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
public struct PhrasesStrings: Sendable {
  private let shell: ShellStrings

  /// Creates a phrases string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  /// Creates a phrases string source for `localeIdentifier`, for example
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

  // MARK: Search and list

  /// Title of the phrases screen, from the shell string table.
  public var screenTitle: String { string(ShellStringKey.screenTitle(.phrases)) }

  /// Accessibility label and prompt of the phrase search field.
  public var searchLabel: String { string(PhrasesStringKey.searchLabel) }

  /// Accessibility hint of the search field.
  public var searchHint: String { string(PhrasesStringKey.searchHint) }

  /// Clear-search action label.
  public var searchClearAction: String { string(PhrasesStringKey.searchClear) }

  /// Accessibility label of the phrase list.
  public var listLabel: String { string(PhrasesStringKey.listLabel) }

  /// Title of the favorites section.
  public var favoritesSectionTitle: String { string(PhrasesStringKey.sectionFavorites) }

  /// Title of the section with phrases that are not favorites.
  public var otherSectionTitle: String { string(PhrasesStringKey.sectionOther) }

  /// Title of the empty state, shown when the bank has no phrases.
  public var emptyTitle: String { string(PhrasesStringKey.emptyTitle) }

  /// Body of the empty state.
  public var emptyBody: String { string(PhrasesStringKey.emptyBody) }

  /// Title of the no-search-results state.
  public var noResultsTitle: String { string(PhrasesStringKey.noResultsTitle) }

  /// Body of the no-search-results state.
  public var noResultsBody: String { string(PhrasesStringKey.noResultsBody) }

  /// Label announced while phrases load.
  public var loadingLabel: String { string(PhrasesStringKey.loadingLabel) }

  // MARK: Add and edit form

  /// Title of the add form and label of the add action.
  public var addTitle: String { string(PhrasesStringKey.addTitle) }

  /// Accessibility hint of the add action.
  public var addHint: String { string(PhrasesStringKey.addHint) }

  /// Title of the edit form.
  public var editTitle: String { string(PhrasesStringKey.editTitle) }

  /// Label of the phrase text field.
  public var textFieldLabel: String { string(PhrasesStringKey.formTextLabel) }

  /// Hint of the phrase text field.
  public var textFieldHint: String { string(PhrasesStringKey.formTextHint) }

  /// Label of the language picker.
  public var languageFieldLabel: String { string(PhrasesStringKey.formLanguageLabel) }

  /// Label of the tags field.
  public var tagsFieldLabel: String { string(PhrasesStringKey.formTagsLabel) }

  /// Hint of the tags field.
  public var tagsFieldHint: String { string(PhrasesStringKey.formTagsHint) }

  /// Label of the favorite toggle in the form.
  public var favoriteFieldLabel: String { string(PhrasesStringKey.formFavoriteLabel) }

  /// Hint of the favorite toggle in the form.
  public var favoriteFieldHint: String { string(PhrasesStringKey.formFavoriteHint) }

  /// Save action of the form.
  public var saveAction: String { string(PhrasesStringKey.formSave) }

  /// Hint of the save action.
  public var saveHint: String { string(PhrasesStringKey.formSaveHint) }

  /// Cancel action of the form and of the delete confirmation.
  public var cancelAction: String { string(PhrasesStringKey.formCancel) }

  /// Hint of the cancel action.
  public var cancelHint: String { string(PhrasesStringKey.formCancelHint) }

  /// Display name of `language`, for the language picker.
  public func languageName(for language: LanguageTag) -> String {
    if language == .brazilianPortuguese {
      return string(PhrasesStringKey.languageBrazilianPortuguese)
    }
    if language == .english {
      return string(PhrasesStringKey.languageEnglish)
    }
    return language.rawValue
  }

  // MARK: Row actions

  /// Label of the favorite action on a phrase that is not a favorite.
  public var favoriteAddAction: String { string(PhrasesStringKey.rowFavoriteAdd) }

  /// Label of the favorite action on a favorite phrase.
  public var favoriteRemoveAction: String { string(PhrasesStringKey.rowFavoriteRemove) }

  /// Hint of the favorite action on a phrase that is not a favorite.
  public var favoriteAddHint: String { string(PhrasesStringKey.rowFavoriteAddHint) }

  /// Hint of the favorite action on a favorite phrase.
  public var favoriteRemoveHint: String { string(PhrasesStringKey.rowFavoriteRemoveHint) }

  /// Edit action of a phrase row.
  public var editAction: String { string(PhrasesStringKey.rowEdit) }

  /// Hint of the edit action.
  public var editHint: String { string(PhrasesStringKey.rowEditHint) }

  /// Delete action of a phrase row.
  public var deleteAction: String { string(PhrasesStringKey.rowDelete) }

  /// Hint of the delete action.
  public var deleteHint: String { string(PhrasesStringKey.rowDeleteHint) }

  // MARK: Delete confirmation and undo

  /// Title of the delete confirmation.
  public var deleteConfirmTitle: String { string(PhrasesStringKey.deleteConfirmTitle) }

  /// Body of the delete confirmation.
  public var deleteConfirmBody: String { string(PhrasesStringKey.deleteConfirmBody) }

  /// Confirm action of the delete confirmation.
  public var deleteConfirmAction: String { string(PhrasesStringKey.deleteConfirmAction) }

  /// Message announced after a phrase was deleted.
  public var undoMessage: String { string(PhrasesStringKey.undoMessage) }

  /// Undo action of the undo bar.
  public var undoAction: String { string(PhrasesStringKey.undoAction) }

  /// Hint of the undo action.
  public var undoHint: String { string(PhrasesStringKey.undoHint) }

  /// Dismiss action of the undo bar.
  public var undoDismissAction: String { string(PhrasesStringKey.undoDismiss) }

  // MARK: Errors

  /// Content-free text for a repository error. No phrase text is included,
  /// so the text is safe to show and to log (NFR-023).
  public func errorText(for error: RepositoryError) -> String {
    switch error {
    case .emptyText:
      return string(PhrasesStringKey.errorEmptyText)
    case .textTooLong:
      return string(PhrasesStringKey.errorTextTooLong)
    case .emptyTag:
      return string(PhrasesStringKey.errorEmptyTag)
    case .notFound:
      return string(PhrasesStringKey.errorNotFound)
    case .undoUnavailable:
      return string(PhrasesStringKey.errorUndoUnavailable)
    case .schemaTooNew, .migrationFailed, .storeCorrupted, .storageFailure:
      return string(PhrasesStringKey.errorStorage)
    }
  }
}

/// Keys of the phrases string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell key-coverage test enforces that.
public enum PhrasesStringKey {
  /// Search field label.
  public static let searchLabel = "phrases.search.label"
  /// Search field hint.
  public static let searchHint = "phrases.search.hint"
  /// Clear-search action.
  public static let searchClear = "phrases.search.clear"
  /// Phrase list accessibility label.
  public static let listLabel = "phrases.list.label"
  /// Favorites section title.
  public static let sectionFavorites = "phrases.section.favorites"
  /// Non-favorites section title.
  public static let sectionOther = "phrases.section.other"
  /// Empty state title.
  public static let emptyTitle = "phrases.empty.title"
  /// Empty state body.
  public static let emptyBody = "phrases.empty.body"
  /// No-results state title.
  public static let noResultsTitle = "phrases.noResults.title"
  /// No-results state body.
  public static let noResultsBody = "phrases.noResults.body"
  /// Loading label.
  public static let loadingLabel = "phrases.loading.label"
  /// Add form title and add action.
  public static let addTitle = "phrases.add.title"
  /// Add action hint.
  public static let addHint = "phrases.add.hint"
  /// Edit form title.
  public static let editTitle = "phrases.edit.title"
  /// Phrase text field label.
  public static let formTextLabel = "phrases.form.text.label"
  /// Phrase text field hint.
  public static let formTextHint = "phrases.form.text.hint"
  /// Language field label.
  public static let formLanguageLabel = "phrases.form.language.label"
  /// Tags field label.
  public static let formTagsLabel = "phrases.form.tags.label"
  /// Tags field hint.
  public static let formTagsHint = "phrases.form.tags.hint"
  /// Favorite field label.
  public static let formFavoriteLabel = "phrases.form.favorite.label"
  /// Favorite field hint.
  public static let formFavoriteHint = "phrases.form.favorite.hint"
  /// Save action.
  public static let formSave = "phrases.form.action.save"
  /// Save action hint.
  public static let formSaveHint = "phrases.form.action.save.hint"
  /// Cancel action.
  public static let formCancel = "phrases.form.action.cancel"
  /// Cancel action hint.
  public static let formCancelHint = "phrases.form.action.cancel.hint"
  /// Display name of English.
  public static let languageEnglish = "phrases.language.english"
  /// Display name of Brazilian Portuguese.
  public static let languageBrazilianPortuguese = "phrases.language.brazilianPortuguese"
  /// Favorite action on a non-favorite phrase.
  public static let rowFavoriteAdd = "phrases.row.favorite.add"
  /// Favorite action on a favorite phrase.
  public static let rowFavoriteRemove = "phrases.row.favorite.remove"
  /// Hint of adding a favorite.
  public static let rowFavoriteAddHint = "phrases.row.favorite.add.hint"
  /// Hint of removing a favorite.
  public static let rowFavoriteRemoveHint = "phrases.row.favorite.remove.hint"
  /// Edit action.
  public static let rowEdit = "phrases.row.edit"
  /// Edit action hint.
  public static let rowEditHint = "phrases.row.edit.hint"
  /// Delete action.
  public static let rowDelete = "phrases.row.delete"
  /// Delete action hint.
  public static let rowDeleteHint = "phrases.row.delete.hint"
  /// Delete confirmation title.
  public static let deleteConfirmTitle = "phrases.delete.confirm.title"
  /// Delete confirmation body.
  public static let deleteConfirmBody = "phrases.delete.confirm.body"
  /// Delete confirmation action.
  public static let deleteConfirmAction = "phrases.delete.confirm.action"
  /// Undo bar message.
  public static let undoMessage = "phrases.undo.message"
  /// Undo action.
  public static let undoAction = "phrases.undo.action"
  /// Undo action hint.
  public static let undoHint = "phrases.undo.hint"
  /// Undo bar dismiss action.
  public static let undoDismiss = "phrases.undo.action.dismiss"
  /// Error for empty text.
  public static let errorEmptyText = "phrases.error.emptyText"
  /// Error for text that is too long.
  public static let errorTextTooLong = "phrases.error.textTooLong"
  /// Error for an empty tag.
  public static let errorEmptyTag = "phrases.error.emptyTag"
  /// Error for a missing phrase.
  public static let errorNotFound = "phrases.error.notFound"
  /// Error for an unavailable undo.
  public static let errorUndoUnavailable = "phrases.error.undoUnavailable"
  /// Error for storage failures.
  public static let errorStorage = "phrases.error.storage"

  /// Label of the group with every phrase.
  public static let groupAll = "phrases.group.all"
  /// Shown when no phrase is a favorite.
  public static let groupFavoritesEmpty = "phrases.group.favorites.empty"
  /// Leaves Edit mode.
  public static let editDone = "phrases.edit.done"
  /// Says tiles do not speak while editing.
  public static let editNote = "phrases.edit.note"
  /// Speaks the draft.
  public static let formHear = "phrases.form.action.hear"
  /// Adds the searched words; `%@` is the search text.
  public static let noResultsAdd = "phrases.noResults.add"

  /// Every phrases key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      searchLabel, searchHint, searchClear, listLabel, sectionFavorites, sectionOther, emptyTitle,
      emptyBody,
      noResultsTitle, noResultsBody, loadingLabel, addTitle, addHint, editTitle, formTextLabel,
      formTextHint, formLanguageLabel, formTagsLabel, formTagsHint, formFavoriteLabel,
      formFavoriteHint, formSave, formSaveHint, formCancel, formCancelHint, languageEnglish,
      languageBrazilianPortuguese, rowFavoriteAdd, rowFavoriteRemove, rowFavoriteAddHint,
      rowFavoriteRemoveHint, rowEdit, rowEditHint, rowDelete, rowDeleteHint, deleteConfirmTitle,
      deleteConfirmBody, deleteConfirmAction, undoMessage, undoAction, undoHint, undoDismiss,
      errorEmptyText, errorTextTooLong, errorEmptyTag, errorNotFound, errorUndoUnavailable,
      errorStorage, groupAll, groupFavoritesEmpty, editDone, editNote, formHear, noResultsAdd,
    ]
  }
}
