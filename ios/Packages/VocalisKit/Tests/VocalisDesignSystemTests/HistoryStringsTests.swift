import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

/// Key coverage and mapping tests of the history strings (V2-T09).
/// The shell key-coverage tests already require every
/// ``HistoryStringKey/all`` entry in both locales; these tests pin the
/// history-specific lookups, the source labels and the content-free error
/// texts.
@Suite("HistoryStrings")
struct HistoryStringsTests {
  static let locales = ["en", "pt-BR"]

  @Test(arguments: locales)
  func everyHistoryKeyResolvesToNonEmptyText(locale: String) {
    let strings = HistoryStrings(localeIdentifier: locale)
    for key in HistoryStringKey.all {
      let text = strings.string(key)
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(text != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) cannot resolve \(key)")
    }
  }

  @Test func historyKeysAreUniqueAndPartOfShellKeys() {
    #expect(Set(HistoryStringKey.all).count == HistoryStringKey.all.count)
    #expect(Set(ShellStringKey.all).isSuperset(of: HistoryStringKey.all))
  }

  @Test func portugueseDiffersFromEnglish() {
    let english = HistoryStrings(localeIdentifier: "en")
    let portuguese = HistoryStrings(localeIdentifier: "pt-BR")
    #expect(english.searchLabel == "Search history")
    #expect(portuguese.searchLabel == "Buscar histórico")
    #expect(english.settingsToggleLabel == "Save history")
    #expect(portuguese.settingsToggleLabel == "Salvar histórico")
    for key in HistoryStringKey.all {
      #expect(
        english.string(key) != portuguese.string(key),
        "\(key) is identical in en and pt-BR")
    }
  }

  @Test func screenTitleMatchesShellHistoryTitle() {
    for locale in Self.locales {
      let history = HistoryStrings(localeIdentifier: locale)
      let shell = ShellStrings(localeIdentifier: locale)
      #expect(history.screenTitle == shell.screenTitle(for: .history))
    }
  }

  @Test(arguments: locales)
  func everySourceHasADistinctLocalizedLabel(locale: String) {
    let strings = HistoryStrings(localeIdentifier: locale)
    let labels = UtteranceSource.allCases.map { strings.sourceLabel(for: $0) }
    #expect(Set(labels).count == UtteranceSource.allCases.count)
    for label in labels {
      #expect(!label.isEmpty)
    }
  }

  @Test(arguments: locales)
  func rowActionAndFeedbackTextIsLocalized(locale: String) {
    let strings = HistoryStrings(localeIdentifier: locale)
    for text in [
      strings.speakAction, strings.speakHint, strings.speakingLabel,
      strings.savePhraseAction, strings.savePhraseHint, strings.savedFeedback,
      strings.dismissAction, strings.speakErrorText,
    ] {
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("history."))
    }
  }

  @Test(arguments: locales)
  func everyRepositoryErrorHasContentFreeText(locale: String) {
    let strings = HistoryStrings(localeIdentifier: locale)
    let version = DataSchemaVersion.initial
    let errors: [RepositoryError] = [
      .emptyText,
      .textTooLong(limit: ContentLimits.maximumTextLength),
      .emptyTag,
      .notFound(id: UUID()),
      .undoUnavailable,
      .schemaTooNew(stored: version.next, supported: version),
      .migrationFailed(from: version, to: version.next),
      .storeCorrupted,
      .storageFailure,
    ]
    for error in errors {
      let text = strings.errorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("history.error."))
    }
    // Distinct failures stay distinct, except the storage group sharing one
    // message by design (schema, migration, corruption, storage).
    #expect(strings.errorText(for: .emptyText) != strings.errorText(for: .emptyTag))
    #expect(strings.errorText(for: .storageFailure) == strings.errorText(for: .storeCorrupted))
  }
}

@Suite("HistoryAccessibilityID")
struct HistoryAccessibilityIDTests {
  @Test func identifiersAreStable() {
    #expect(HistoryAccessibilityID.search == "history-search")
    #expect(HistoryAccessibilityID.list == "history-list")
    #expect(HistoryAccessibilityID.emptyState == "history-empty")
    #expect(HistoryAccessibilityID.noResultsState == "history-no-results")
    #expect(HistoryAccessibilityID.disabledState == "history-disabled")
    #expect(HistoryAccessibilityID.disabledBanner == "history-disabled-banner")
    #expect(HistoryAccessibilityID.clearAction == "history-clear")
    #expect(HistoryAccessibilityID.clearConfirm == "history-clear-confirm")
    #expect(HistoryAccessibilityID.deleteConfirm == "history-delete-confirm")
    #expect(HistoryAccessibilityID.savedFeedback == "history-saved-feedback")
    #expect(HistoryAccessibilityID.dismissFeedback == "history-feedback-dismiss")
    #expect(HistoryAccessibilityID.speakErrorState == "history-speak-error")
    #expect(HistoryAccessibilityID.dismissSpeakError == "history-speak-error-dismiss")
    #expect(HistoryAccessibilityID.settingsToggle == "settings-history-toggle")
    #expect(HistoryAccessibilityID.settingsSection == "settings-history-section")
  }

  @Test func rowIdentifiersCarryTheEntryID() throws {
    let id = try #require(UUID(uuidString: "48000000-0000-0000-0000-000000000001"))
    let entry = HistoryEntry(
      id: id,
      text: "Hello!",
      language: .english,
      source: .text,
      createdAt: Date(timeIntervalSince1970: 0)
    )
    #expect(
      HistoryAccessibilityID.row(id: id) == "history-row-48000000-0000-0000-0000-000000000001")
    #expect(HistoryAccessibilityID.row(entry: entry) == HistoryAccessibilityID.row(id: id))
    #expect(
      HistoryAccessibilityID.delete(id: id)
        == "history-row-48000000-0000-0000-0000-000000000001-delete")
    #expect(HistoryAccessibilityID.delete(entry: entry) == HistoryAccessibilityID.delete(id: id))
    #expect(
      HistoryAccessibilityID.speak(id: id)
        == "history-row-48000000-0000-0000-0000-000000000001-speak")
    #expect(HistoryAccessibilityID.speak(entry: entry) == HistoryAccessibilityID.speak(id: id))
    #expect(
      HistoryAccessibilityID.savePhrase(id: id)
        == "history-row-48000000-0000-0000-0000-000000000001-save-phrase")
    #expect(
      HistoryAccessibilityID.savePhrase(entry: entry)
        == HistoryAccessibilityID.savePhrase(id: id))
    #expect(
      HistoryAccessibilityID.speaking(id: id)
        == "history-row-48000000-0000-0000-0000-000000000001-speaking")
    #expect(
      HistoryAccessibilityID.speaking(entry: entry)
        == HistoryAccessibilityID.speaking(id: id))
  }

  @Test func identifiersDoNotCollideWithPhrasesOrShell() {
    let id = UUID()
    let shell = AppDestination.allCases.flatMap {
      [
        ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0),
        ShellAccessibilityID.placeholderBody($0),
      ]
    }
    let phrases: [String] = [
      PhrasesAccessibilityID.search, PhrasesAccessibilityID.add, PhrasesAccessibilityID.list,
      PhrasesAccessibilityID.emptyState, PhrasesAccessibilityID.noResultsState,
      PhrasesAccessibilityID.undoBar, PhrasesAccessibilityID.form,
      PhrasesAccessibilityID.deleteConfirm,
    ]
    let history: [String] = [
      HistoryAccessibilityID.search, HistoryAccessibilityID.searchClear,
      HistoryAccessibilityID.list, HistoryAccessibilityID.loadingState,
      HistoryAccessibilityID.emptyState, HistoryAccessibilityID.noResultsState,
      HistoryAccessibilityID.disabledState, HistoryAccessibilityID.disabledBanner,
      HistoryAccessibilityID.errorState, HistoryAccessibilityID.clearAction,
      HistoryAccessibilityID.clearConfirm, HistoryAccessibilityID.deleteConfirm,
      HistoryAccessibilityID.settingsSection, HistoryAccessibilityID.settingsToggle,
      HistoryAccessibilityID.settingsExplanation,
      HistoryAccessibilityID.settingsDeleteExisting,
      HistoryAccessibilityID.settingsDeleteExistingConfirm,
      HistoryAccessibilityID.savedFeedback, HistoryAccessibilityID.dismissFeedback,
      HistoryAccessibilityID.speakErrorState, HistoryAccessibilityID.dismissSpeakError,
      HistoryAccessibilityID.row(id: id), HistoryAccessibilityID.delete(id: id),
      HistoryAccessibilityID.speak(id: id), HistoryAccessibilityID.savePhrase(id: id),
      HistoryAccessibilityID.speaking(id: id),
    ]
    #expect(Set(history).count == history.count)
    #expect(Set(history).isDisjoint(with: phrases))
    #expect(Set(history).isDisjoint(with: shell))
  }
}
