import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

/// Key coverage and mapping tests of the phrases strings (V2-T08).
/// The shell key-coverage tests already require every
/// ``PhrasesStringKey/all`` entry in both locales; these tests pin the
/// phrases-specific lookups and the content-free error texts.
@Suite("PhrasesStrings")
struct PhrasesStringsTests {
  static let locales = ["en", "pt-BR"]

  @Test(arguments: locales)
  func everyPhrasesKeyResolvesToNonEmptyText(locale: String) {
    let strings = PhrasesStrings(localeIdentifier: locale)
    for key in PhrasesStringKey.all {
      let text = strings.string(key)
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(text != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) cannot resolve \(key)")
    }
  }

  @Test func phrasesKeysAreUniqueAndPartOfShellKeys() {
    #expect(Set(PhrasesStringKey.all).count == PhrasesStringKey.all.count)
    #expect(Set(ShellStringKey.all).isSuperset(of: PhrasesStringKey.all))
  }

  @Test func portugueseDiffersFromEnglish() {
    let english = PhrasesStrings(localeIdentifier: "en")
    let portuguese = PhrasesStrings(localeIdentifier: "pt-BR")
    #expect(english.searchLabel == "Search phrases")
    #expect(portuguese.searchLabel == "Buscar frases")
    #expect(english.addTitle == "Add phrase")
    #expect(portuguese.addTitle == "Adicionar frase")
    #expect(english.undoAction == "Undo")
    #expect(portuguese.undoAction == "Desfazer")
    for key in PhrasesStringKey.all where !key.hasPrefix("phrases.language") {
      #expect(
        english.string(key) != portuguese.string(key),
        "\(key) is identical in en and pt-BR")
    }
  }

  @Test func screenTitleMatchesShellPhrasesTitle() {
    for locale in Self.locales {
      let phrases = PhrasesStrings(localeIdentifier: locale)
      let shell = ShellStrings(localeIdentifier: locale)
      #expect(phrases.screenTitle == shell.screenTitle(for: .phrases))
    }
  }

  @Test(arguments: locales)
  func languageNamesAreLocalized(locale: String) {
    let strings = PhrasesStrings(localeIdentifier: locale)
    #expect(!strings.languageName(for: .english).isEmpty)
    #expect(!strings.languageName(for: .brazilianPortuguese).isEmpty)
    #expect(strings.languageName(for: .english) != strings.languageName(for: .brazilianPortuguese))
    let custom = LanguageTag(rawValue: "es") ?? .english
    #expect(strings.languageName(for: custom) == "es")
  }

  @Test(arguments: locales)
  func everyRepositoryErrorHasContentFreeText(locale: String) {
    let strings = PhrasesStrings(localeIdentifier: locale)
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
    var texts: [String] = []
    for error in errors {
      let text = strings.errorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("phrases.error."))
      texts.append(text)
    }
    // Distinct failures stay distinct, except the storage group sharing one
    // message by design (schema, migration, corruption, storage).
    #expect(strings.errorText(for: .emptyText) != strings.errorText(for: .emptyTag))
    #expect(strings.errorText(for: .storageFailure) == strings.errorText(for: .storeCorrupted))
  }

  @Test func emptyTextAndTooLongTextsAreDistinct() {
    for locale in Self.locales {
      let strings = PhrasesStrings(localeIdentifier: locale)
      #expect(
        strings.errorText(for: .emptyText)
          != strings.errorText(for: .textTooLong(limit: 1)))
    }
  }
}

@Suite("PhrasesAccessibilityID")
struct PhrasesAccessibilityIDTests {
  @Test func identifiersAreStable() {
    #expect(PhrasesAccessibilityID.search == "phrases-search")
    #expect(PhrasesAccessibilityID.add == "phrases-add")
    #expect(PhrasesAccessibilityID.list == "phrases-list")
    #expect(PhrasesAccessibilityID.emptyState == "phrases-empty")
    #expect(PhrasesAccessibilityID.noResultsState == "phrases-no-results")
    #expect(PhrasesAccessibilityID.undoBar == "phrases-undo-bar")
    #expect(PhrasesAccessibilityID.undoAction == "phrases-undo-action")
    #expect(PhrasesAccessibilityID.formSave == "phrases-form-save")
    #expect(PhrasesAccessibilityID.formErrorState == "phrases-form-error")
    #expect(PhrasesAccessibilityID.deleteConfirm == "phrases-delete-confirm")
    #expect(PhrasesAccessibilityID.formErrorState != PhrasesAccessibilityID.errorState)
    #expect(PhrasesAccessibilityID.speakSheet == "phrases-speak-sheet")
    #expect(PhrasesAccessibilityID.speakDone == "phrases-speak-done")
    #expect(PhrasesAccessibilityID.speakVoiceNotice == "phrases-speak-voice-notice")
    #expect(PhrasesAccessibilityID.speakFallback == "phrases-speak-fallback")
    #expect(PhrasesAccessibilityID.speakRetry == "phrases-speak-retry")
  }

  @Test func rowIdentifiersCarryThePhraseID() {
    let id = UUID(uuidString: "50000000-0000-0000-0000-000000000001") ?? UUID()
    #expect(
      PhrasesAccessibilityID.row(id: id) == "phrases-row-50000000-0000-0000-0000-000000000001")
    #expect(
      PhrasesAccessibilityID.favorite(id: id)
        == "phrases-row-50000000-0000-0000-0000-000000000001-favorite")
    #expect(
      PhrasesAccessibilityID.edit(id: id)
        == "phrases-row-50000000-0000-0000-0000-000000000001-edit")
    #expect(
      PhrasesAccessibilityID.delete(id: id)
        == "phrases-row-50000000-0000-0000-0000-000000000001-delete")
    #expect(
      PhrasesAccessibilityID.speak(id: id)
        == "phrases-row-50000000-0000-0000-0000-000000000001-speak")
  }

  @Test func identifiersDoNotCollideWithShellIdentifiers() {
    let shell = AppDestination.allCases.flatMap {
      [
        ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0),
        ShellAccessibilityID.placeholderBody($0),
      ]
    }
    let phrases: [String] = [
      PhrasesAccessibilityID.search, PhrasesAccessibilityID.add, PhrasesAccessibilityID.list,
      PhrasesAccessibilityID.favoritesSection, PhrasesAccessibilityID.otherSection,
      PhrasesAccessibilityID.emptyState, PhrasesAccessibilityID.emptyAdd,
      PhrasesAccessibilityID.noResultsState, PhrasesAccessibilityID.loadingState,
      PhrasesAccessibilityID.errorState, PhrasesAccessibilityID.formErrorState,
      PhrasesAccessibilityID.deleteConfirm, PhrasesAccessibilityID.undoBar,
      PhrasesAccessibilityID.undoAction, PhrasesAccessibilityID.undoDismiss,
      PhrasesAccessibilityID.form, PhrasesAccessibilityID.formText,
      PhrasesAccessibilityID.formLanguage, PhrasesAccessibilityID.formTags,
      PhrasesAccessibilityID.formFavorite, PhrasesAccessibilityID.formSave,
      PhrasesAccessibilityID.formCancel, PhrasesAccessibilityID.searchClear,
      PhrasesAccessibilityID.speakSheet, PhrasesAccessibilityID.speakDone,
      PhrasesAccessibilityID.speakVoiceNotice, PhrasesAccessibilityID.speakFallback,
      PhrasesAccessibilityID.speakRetry,
    ]
    #expect(Set(phrases).count == phrases.count)
    #expect(Set(shell).isDisjoint(with: phrases))
    #expect(phrases.contains("phrases-add"))
    #expect(!shell.contains("phrases-add"))
  }
}
