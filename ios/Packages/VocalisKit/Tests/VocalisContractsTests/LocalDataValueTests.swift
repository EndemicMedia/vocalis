import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("LanguageTag")
struct LanguageTagTests {
  @Test func mvpConstantsAreFrozen() {
    #expect(LanguageTag.english.rawValue == "en")
    #expect(LanguageTag.brazilianPortuguese.rawValue == "pt-BR")
    #expect(LanguageTag.mvpLanguages == [.english, .brazilianPortuguese])
  }

  @Test(arguments: ["pt-BR", "pt-br", "PT-br", "pt_BR", "pt_br"])
  func canonicalizesCaseAndSeparator(rawValue: String) {
    #expect(LanguageTag(rawValue: rawValue) == .brazilianPortuguese)
  }

  @Test func canonicalizesScriptAndKeepsOtherSubtags() {
    #expect(LanguageTag(rawValue: "ZH-hant-tw")?.rawValue == "zh-Hant-TW")
    #expect(LanguageTag(rawValue: "es-419")?.rawValue == "es-419")
    #expect(LanguageTag(rawValue: "EN")?.rawValue == "en")
  }

  @Test(arguments: ["", "-", "pt-", "-BR", "pt--BR", "pt BR", "português", "abcdefghi", "en-US-"])
  func rejectsMalformedTags(rawValue: String) {
    #expect(LanguageTag(rawValue: rawValue) == nil)
  }

  @Test func codableRoundTripsAndRejectsMalformed() throws {
    let data = try JSONEncoder().encode([LanguageTag.brazilianPortuguese])
    #expect(String(decoding: data, as: UTF8.self) == #"["pt-BR"]"#)
    #expect(try JSONDecoder().decode([LanguageTag].self, from: data) == [.brazilianPortuguese])
    #expect(throws: DecodingError.self) {
      _ = try JSONDecoder().decode([LanguageTag].self, from: Data(#"["pt BR"]"#.utf8))
    }
  }
}

@Suite("DataSchemaVersion")
struct DataSchemaVersionTests {
  @Test func initialIsOneAndNextCountsUp() {
    #expect(DataSchemaVersion.initial.rawValue == 1)
    #expect(DataSchemaVersion.initial.next.rawValue == 2)
    #expect(DataSchemaVersion.initial.next.next.rawValue == 3)
    #expect(DataSchemaVersion(rawValue: 2) == DataSchemaVersion.initial.next)
  }

  @Test(arguments: [0, -1, Int.min])
  func rejectsUnversionedValues(rawValue: Int) {
    #expect(DataSchemaVersion(rawValue: rawValue) == nil)
  }

  @Test func ordersOlderFirst() {
    let initial = DataSchemaVersion.initial
    #expect(initial < initial.next)
    #expect(!(initial.next < initial))
    #expect(
      [initial.next.next, initial, initial.next].sorted() == [
        initial, initial.next, initial.next.next,
      ])
  }

  @Test func descriptionIsContentFree() {
    #expect(DataSchemaVersion.initial.description == "v1")
  }

  @Test func codableRoundTripsAndRejectsUnversionedStamp() throws {
    let data = try JSONEncoder().encode([DataSchemaVersion.initial.next])
    #expect(String(decoding: data, as: UTF8.self) == "[2]")
    #expect(try JSONDecoder().decode([DataSchemaVersion].self, from: data) == [.initial.next])
    #expect(throws: DecodingError.self) {
      _ = try JSONDecoder().decode([DataSchemaVersion].self, from: Data("[0]".utf8))
    }
  }
}

@Suite("SearchQuery")
struct SearchQueryTests {
  @Test func trimsSurroundingWhitespace() {
    #expect(SearchQuery("  água \n").text == "água")
    #expect(SearchQuery(" \t\n").isEmpty)
    #expect(SearchQuery.everything.isEmpty)
  }

  @Test func emptyQueryMatchesEverything() {
    #expect(SearchQuery("").matches(""))
    #expect(SearchQuery("   ").matches("anything"))
    #expect(SearchQuery.everything.matches(any: []))
  }

  @Test(arguments: [
    ("voce", "Você pode repetir?"),
    ("AGUA", "Água, por favor."),
    ("ola", "Olá!"),
    ("moment", "I need a moment, please."),
    ("ＡＢＣ", "abc"),
  ])
  func matchesIgnoringCaseDiacriticsAndWidth(query: String, field: String) {
    #expect(SearchQuery(query).matches(field))
  }

  @Test func rejectsNonMatchingFields() {
    #expect(!SearchQuery("coffee").matches("Água, por favor."))
    #expect(!SearchQuery("coffee").matches(any: []))
    #expect(SearchQuery("reply").matches(any: ["Hello", "reply"]))
  }
}

@Suite("ContentLimits")
struct ContentLimitsTests {
  @Test func limitsAreFrozen() {
    #expect(ContentLimits.maximumTextLength == 1_000)
    #expect(ContentLimits.maximumDisplayNameLength == 100)
    #expect(HistoryEntry.defaultRetentionLimit == 1_000)
  }

  @Test(arguments: ["", " ", "\n\t ", "\u{3000}"])
  func rejectsEmptyText(text: String) {
    #expect(throws: RepositoryError.emptyText) {
      try ContentLimits.validate(text)
    }
  }

  @Test func acceptsTextAtLimitAndRejectsAbove() throws {
    try ContentLimits.validate(String(repeating: "a", count: 1_000))
    #expect(throws: RepositoryError.textTooLong(limit: 1_000)) {
      try ContentLimits.validate(String(repeating: "a", count: 1_001))
    }
  }

  @Test func countsGraphemeClustersNotScalars() throws {
    let flag = "🇧🇷"
    try ContentLimits.validate(String(repeating: flag, count: 3), maximumLength: 3)
    #expect(throws: RepositoryError.textTooLong(limit: 3)) {
      try ContentLimits.validate(String(repeating: flag, count: 4), maximumLength: 3)
    }
  }
}

@Suite("Phrase value types")
struct PhraseValueTests {
  @Test func sourceRawValuesAreFrozen() {
    #expect(
      PhraseSource.allCases.map(\.rawValue) == [
        "authored", "seeded", "savedFromUtterance", "imported",
      ])
  }

  @Test func contentValidationRejectsEmptyTextAndTags() throws {
    try LocalDataFixtures.englishContent.validate()
    #expect(throws: RepositoryError.emptyText) {
      try PhraseContent(text: "  ", language: .english).validate()
    }
    #expect(throws: RepositoryError.emptyTag) {
      try PhraseContent(text: "Hi", language: .english, tags: ["ok", " "]).validate()
    }
  }

  @Test func itemExposesEditableContent() {
    let phrase = LocalDataFixtures.starterPhrases[0]
    #expect(phrase.content == PhraseContent(text: "Hello!", language: .english, tags: ["greeting"]))
  }

  @Test func itemMatchesTextOrTags() {
    let phrase = LocalDataFixtures.starterPhrases[3]
    #expect(phrase.matches(SearchQuery("agua")))
    #expect(phrase.matches(SearchQuery("NECESSIDADES")))
    #expect(!phrase.matches(SearchQuery("greeting")))
  }

  @Test func listOrderIsCreatedAtThenID() {
    let date = LocalDataFixtures.referenceDate
    let first = PhraseItem(
      id: LocalDataFixtures.fixtureID(2), text: "b", language: .english,
      createdAt: date, updatedAt: date.addingTimeInterval(99))
    let tieLater = PhraseItem(
      id: LocalDataFixtures.fixtureID(3), text: "a", language: .english,
      createdAt: date, updatedAt: date)
    let older = PhraseItem(
      id: LocalDataFixtures.fixtureID(9), text: "c", language: .english,
      createdAt: date.addingTimeInterval(-1), updatedAt: date)
    #expect(
      [tieLater, first, older].sorted(by: PhraseItem.precedesInList) == [
        older, first, tieLater,
      ])
  }

  @Test func filterCombinesFavoritesLanguageAndQuery() {
    let phrases = LocalDataFixtures.starterPhrases
    #expect(phrases.filter(PhraseFilter.all.includes) == phrases)
    #expect(phrases.filter(PhraseFilter.favorites.includes).map(\.text) == ["Hello!", "Olá!"])
    let portuguese = PhraseFilter(language: .brazilianPortuguese)
    #expect(phrases.filter(portuguese.includes).map(\.text) == ["Olá!", "Água, por favor."])
    let favoritePortuguese = PhraseFilter(
      query: SearchQuery("ola"), favoritesOnly: true, language: .brazilianPortuguese)
    #expect(phrases.filter(favoritePortuguese.includes).map(\.text) == ["Olá!"])
  }

  @Test func codableRoundTripKeepsEveryField() throws {
    let phrases = LocalDataFixtures.starterPhrases
    let data = try JSONEncoder().encode(phrases)
    #expect(try JSONDecoder().decode([PhraseItem].self, from: data) == phrases)
  }
}

@Suite("History value types")
struct HistoryValueTests {
  @Test func sourceRawValuesAreFrozen() {
    #expect(
      UtteranceSource.allCases.map(\.rawValue) == [
        "text", "speech", "phraseBank", "imported",
      ])
  }

  @Test func draftValidationUsesSharedRule() throws {
    try HistoryDraft(text: "Hi", language: .english, source: .text).validate()
    #expect(throws: RepositoryError.emptyText) {
      try HistoryDraft(text: "\n", language: .english, source: .text).validate()
    }
  }

  @Test func listOrderIsNewestFirstThenIDDescending() {
    let date = LocalDataFixtures.referenceDate
    let older = HistoryEntry(
      id: LocalDataFixtures.fixtureID(9), text: "a", language: .english, source: .text,
      createdAt: date)
    let newerLowID = HistoryEntry(
      id: LocalDataFixtures.fixtureID(1), text: "b", language: .english, source: .text,
      createdAt: date.addingTimeInterval(1))
    let newerHighID = HistoryEntry(
      id: LocalDataFixtures.fixtureID(2), text: "c", language: .english, source: .text,
      createdAt: date.addingTimeInterval(1))
    #expect(
      [older, newerLowID, newerHighID].sorted(by: HistoryEntry.precedesInList) == [
        newerHighID, newerLowID, older,
      ])
  }

  @Test func filterMatchesText() {
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(1), text: "Você pode repetir?",
      language: .brazilianPortuguese, source: .speech, createdAt: LocalDataFixtures.referenceDate)
    #expect(HistoryFilter.all.includes(entry))
    #expect(HistoryFilter(query: SearchQuery("VOCE")).includes(entry))
    #expect(!HistoryFilter(query: SearchQuery("coffee")).includes(entry))
  }

  @Test func appendResultExposesEntry() {
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(1), text: "Hi", language: .english, source: .text,
      createdAt: LocalDataFixtures.referenceDate)
    #expect(HistoryAppendResult.recorded(entry).entry == entry)
    #expect(HistoryAppendResult.historyDisabled.entry == nil)
  }
}

@Suite("Settings value types")
struct SettingsValueTests {
  @Test func defaultsTurnHistoryOnWithNoName() {
    let settings = AppSettings.defaults(primaryLanguage: .brazilianPortuguese)
    #expect(settings.isHistoryEnabled)
    #expect(settings.profile.displayName == nil)
    #expect(settings.profile.primaryLanguage == .brazilianPortuguese)
  }

  @Test func profileValidation() throws {
    try ProfileBasics(primaryLanguage: .english).validate()
    try ProfileBasics(displayName: " Ana ", primaryLanguage: .english).validate()
    try ProfileBasics(
      displayName: String(repeating: "a", count: 100), primaryLanguage: .english
    ).validate()
    #expect(throws: RepositoryError.emptyText) {
      try ProfileBasics(displayName: "  ", primaryLanguage: .english).validate()
    }
    #expect(throws: RepositoryError.textTooLong(limit: 100)) {
      try ProfileBasics(
        displayName: String(repeating: "a", count: 101), primaryLanguage: .english
      ).validate()
    }
  }

  @Test func codableRoundTrip() throws {
    let settings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: "Ana", primaryLanguage: .brazilianPortuguese)
    )
    let data = try JSONEncoder().encode(settings)
    #expect(try JSONDecoder().decode(AppSettings.self, from: data) == settings)
  }
}
