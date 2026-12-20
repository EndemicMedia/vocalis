import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Asserts `operation` throws `expected` and records an issue otherwise.
private func expectRepositoryError<T>(
  _ expected: RepositoryError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as RepositoryError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

/// Compile check: one pure-delegating type satisfies all three frozen
/// repositories at once, so a single store may conform to each of them.
private struct AllRepositoriesFake: PhraseRepository, HistoryRepository,
  SettingsRepository
{
  let phraseRepository: FakePhraseRepository
  let historyRepository: FakeHistoryRepository
  let settingsRepository: FakeSettingsRepository

  var origin: ServiceOrigin { .fake }

  let historyRetentionLimit: Int

  func phrases(matching filter: PhraseFilter) async throws(RepositoryError) -> [PhraseItem] {
    try await phraseRepository.phrases(matching: filter)
  }

  @discardableResult
  func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem {
    try await phraseRepository.addPhrase(content, source: source, isFavorite: isFavorite)
  }

  @discardableResult
  func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
    -> PhraseItem
  {
    try await phraseRepository.updatePhrase(id: id, with: content)
  }

  @discardableResult
  func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
    -> PhraseItem
  {
    try await phraseRepository.setFavorite(isFavorite, forPhraseID: id)
  }

  @discardableResult
  func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion {
    try await phraseRepository.deletePhrase(id: id)
  }

  @discardableResult
  func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError) -> PhraseItem {
    try await phraseRepository.undoPhraseDeletion(deletion)
  }

  func historyEntries(matching filter: HistoryFilter) async throws(RepositoryError)
    -> [HistoryEntry]
  {
    try await historyRepository.historyEntries(matching: filter)
  }

  @discardableResult
  func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    try await historyRepository.appendHistoryEntry(draft)
  }

  func deleteHistoryEntry(id: UUID) async throws(RepositoryError) {
    try await historyRepository.deleteHistoryEntry(id: id)
  }

  func clearHistory() async throws(RepositoryError) {
    try await historyRepository.clearHistory()
  }

  func settings() async throws(RepositoryError) -> AppSettings {
    try await settingsRepository.settings()
  }

  @discardableResult
  func setHistoryEnabled(_ isEnabled: Bool) async throws(RepositoryError) -> AppSettings {
    try await settingsRepository.setHistoryEnabled(isEnabled)
  }

  @discardableResult
  func setProfileBasics(_ profile: ProfileBasics) async throws(RepositoryError) -> AppSettings {
    try await settingsRepository.setProfileBasics(profile)
  }
}

@Suite("Repository compile check")
struct RepositoryCompileTests {
  @Test func pureProtocolFakeSatisfiesAllThreeRepositories() async throws {
    let settings = FakeSettingsRepository()
    let store = AllRepositoriesFake(
      phraseRepository: FakePhraseRepository(),
      historyRepository: FakeHistoryRepository(settings: settings),
      settingsRepository: settings,
      historyRetentionLimit: HistoryEntry.defaultRetentionLimit
    )
    let phrases: any PhraseRepository = store
    let history: any HistoryRepository = store
    let settingsRepository: any SettingsRepository = store

    let phrase = try await phrases.addPhrase(LocalDataFixtures.englishContent)
    #expect(try await phrases.allPhrases() == [phrase])

    let appended = try await history.appendHistoryEntry(
      HistoryDraft(text: "Hello there", language: .english, source: .text))
    #expect(appended.entry?.text == "Hello there")
    #expect(try await history.allHistoryEntries().map(\.text) == ["Hello there"])

    #expect(try await settingsRepository.isHistoryEnabled())
    #expect(
      try await settingsRepository.profileBasics() == LocalDataFixtures.defaultSettings.profile)

    let environment = AppEnvironment(
      runMode: .test,
      services: [phrases, history, settingsRepository]
    )
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func eachFakeSatisfiesItsProtocol() async throws {
    let phraseRepository: any PhraseRepository = FakePhraseRepository()
    let historyRepository: any HistoryRepository = FakeHistoryRepository()
    let settingsRepository: any SettingsRepository = FakeSettingsRepository()
    #expect(phraseRepository.origin == .fake)
    #expect(historyRepository.origin == .fake)
    #expect(settingsRepository.origin == .fake)
    #expect(try await phraseRepository.allPhrases().isEmpty)
    #expect(try await historyRepository.allHistoryEntries().isEmpty)
    #expect(try await settingsRepository.settings() == LocalDataFixtures.defaultSettings)
  }
}

@Suite("PhraseRepository fake contract")
struct PhraseRepositoryContractTests {
  @Test func addListSearchAndFavorites() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    #expect(try await repository.allPhrases() == LocalDataFixtures.starterPhrases)
    #expect(try await repository.searchPhrases("agua").map(\.text) == ["Água, por favor."])
    #expect(try await repository.searchPhrases("necessidades").map(\.text) == ["Água, por favor."])
    #expect(try await repository.favoritePhrases().map(\.text) == ["Hello!", "Olá!"])

    let added = try await repository.addPhrase(LocalDataFixtures.portugueseContent)
    #expect(added.id == LocalDataFixtures.phraseID(1))
    #expect(added.createdAt == added.updatedAt)
    #expect(added.createdAt == LocalDataFixtures.referenceDate)
    #expect(try await repository.allPhrases().last == added)
  }

  @Test func addRejectsInvalidInputAndWritesNothing() async throws {
    let repository = FakePhraseRepository()
    await expectRepositoryError(.emptyText) {
      try await repository.addPhrase(PhraseContent(text: "  ", language: .english))
    }
    await expectRepositoryError(.textTooLong(limit: 1_000)) {
      try await repository.addPhrase(
        PhraseContent(text: String(repeating: "a", count: 1_001), language: .english))
    }
    await expectRepositoryError(.emptyTag) {
      try await repository.addPhrase(
        PhraseContent(text: "Hi", language: .english, tags: [" "]))
    }
    #expect(try await repository.allPhrases().isEmpty)
    #expect(await repository.writeCount == 0)
  }

  @Test func updateKeepsIdentityAndIsNoOpWhenUnchanged() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let original = LocalDataFixtures.starterPhrases[0]

    let unchanged = try await repository.updatePhrase(id: original.id, with: original.content)
    #expect(unchanged == original)
    #expect(await repository.writeCount == 0)

    let updated = try await repository.updatePhrase(
      id: original.id,
      with: PhraseContent(text: "Hello again!", language: .english, tags: ["greeting"]))
    #expect(updated.id == original.id)
    #expect(updated.source == original.source)
    #expect(updated.isFavorite == original.isFavorite)
    #expect(updated.createdAt == original.createdAt)
    #expect(updated.updatedAt == LocalDataFixtures.referenceDate)
    #expect(updated.text == "Hello again!")
  }

  @Test func updateValidatesBeforeLookupAndReportsMissingPhrases() async throws {
    let repository = FakePhraseRepository()
    let missing = LocalDataFixtures.fixtureID(99)
    await expectRepositoryError(.emptyText) {
      try await repository.updatePhrase(
        id: missing, with: PhraseContent(text: "", language: .english))
    }
    await expectRepositoryError(.notFound(id: missing)) {
      try await repository.updatePhrase(
        id: missing, with: PhraseContent(text: "Hi", language: .english))
    }
    await expectRepositoryError(.notFound(id: missing)) {
      try await repository.setFavorite(true, forPhraseID: missing)
    }
    await expectRepositoryError(.notFound(id: missing)) {
      try await repository.deletePhrase(id: missing)
    }
  }

  @Test func favoriteToggleAndNoOp() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let phrase = LocalDataFixtures.starterPhrases[1]
    let favorited = try await repository.favoritePhrase(id: phrase.id)
    #expect(favorited.isFavorite)
    #expect(favorited.updatedAt == LocalDataFixtures.referenceDate)

    let repeated = try await repository.favoritePhrase(id: phrase.id)
    #expect(repeated == favorited)

    let unfavorited = try await repository.unfavoritePhrase(id: phrase.id)
    #expect(!unfavorited.isFavorite)
    #expect(unfavorited.updatedAt > favorited.updatedAt)
  }

  @Test func deleteAndUndoRestoresExactlyOnce() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let original = LocalDataFixtures.starterPhrases[2]

    let deletion = try await repository.deletePhrase(id: original.id)
    #expect(deletion.phrase == original)
    #expect(
      try await repository.allPhrases().map(\.id) == [
        LocalDataFixtures.starterPhrases[0].id,
        LocalDataFixtures.starterPhrases[1].id,
        LocalDataFixtures.starterPhrases[3].id,
      ])

    let restored = try await repository.undoPhraseDeletion(deletion)
    #expect(restored == original)
    #expect(try await repository.allPhrases() == LocalDataFixtures.starterPhrases)

    await expectRepositoryError(.undoUnavailable) {
      try await repository.undoPhraseDeletion(deletion)
    }
  }

  @Test func foreignAndFabricatedUndoTokensAreRejected() async throws {
    let issuer = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let other = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let original = LocalDataFixtures.starterPhrases[0]
    let deletion = try await issuer.deletePhrase(id: original.id)

    await expectRepositoryError(.undoUnavailable) {
      try await other.undoPhraseDeletion(deletion)
    }
    let fabricated = PhraseDeletion(
      id: LocalDataFixtures.deletionID(99), phrase: original)
    await expectRepositoryError(.undoUnavailable) {
      try await issuer.undoPhraseDeletion(fabricated)
    }
    #expect(await issuer.pendingUndoCount == 1)
  }

  @Test func savePhraseFromHistoryEntryKeepsEntryAndTagsSource() async throws {
    let repository = FakePhraseRepository()
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(1),
      text: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      source: .speech,
      createdAt: LocalDataFixtures.referenceDate
    )
    let saved = try await repository.savePhrase(from: entry, isFavorite: true)
    #expect(saved.source == .savedFromUtterance)
    #expect(saved.isFavorite)
    #expect(saved.text == entry.text)
    #expect(saved.language == entry.language)
    #expect(saved.tags.isEmpty)
  }
}

@Suite("HistoryRepository fake contract")
struct HistoryRepositoryContractTests {
  @Test func appendListsNewestFirstAndSearches() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    let first = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Hello", language: .english, source: .text))
    let second = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Você pode repetir?", language: .brazilianPortuguese, source: .speech))

    #expect(first.entry?.id == LocalDataFixtures.historyID(1))
    #expect(second.entry?.createdAt == LocalDataFixtures.referenceDate.addingTimeInterval(1))
    #expect(
      try await repository.allHistoryEntries().map(\.text) == [
        "Você pode repetir?", "Hello",
      ])
    #expect(try await repository.searchHistory("voce").map(\.text) == ["Você pode repetir?"])
    #expect(try await repository.searchHistory("coffee").isEmpty)
  }

  @Test func appendRejectsInvalidInputAndWritesNothing() async throws {
    let repository = FakeHistoryRepository()
    await expectRepositoryError(.emptyText) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: "\n", language: .english, source: .text))
    }
    await expectRepositoryError(.textTooLong(limit: 1_000)) {
      try await repository.appendHistoryEntry(
        HistoryDraft(
          text: String(repeating: "a", count: 1_001), language: .english, source: .text))
    }
    #expect(try await repository.allHistoryEntries().isEmpty)
  }

  @Test func deleteAndClear() async throws {
    let repository = FakeHistoryRepository()
    let first = try await repository.appendHistoryEntry(
      HistoryDraft(text: "One", language: .english, source: .text))
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Two", language: .english, source: .text))

    let firstID = first.entry?.id
    #expect(firstID != nil)
    guard let firstID else {
      return
    }
    try await repository.deleteHistoryEntry(id: firstID)
    #expect(try await repository.allHistoryEntries().map(\.text) == ["Two"])

    await expectRepositoryError(.notFound(id: firstID)) {
      try await repository.deleteHistoryEntry(id: firstID)
    }

    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
    try await repository.clearHistory()
  }

  @Test func retentionDropsOldestEntries() async throws {
    let repository = FakeHistoryRepository(retentionLimit: 2)
    for text in ["One", "Two", "Three"] {
      _ = try await repository.appendHistoryEntry(
        HistoryDraft(text: text, language: .english, source: .text))
    }
    #expect(try await repository.allHistoryEntries().map(\.text) == ["Three", "Two"])
  }

  @Test func disabledModeStoresNoTextAndKeepsExistingEntries() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Before turning off", language: .english, source: .text))

    _ = try await settings.setHistoryEnabled(false)
    let refused = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Must not be stored", language: .english, source: .speech))
    #expect(refused == .historyDisabled)
    #expect(await repository.disabledAppendCount == 1)
    #expect(await repository.storedTexts() == ["Before turning off"])

    await expectRepositoryError(.emptyText) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: " ", language: .english, source: .text))
    }
    #expect(await repository.disabledAppendCount == 1)

    _ = try await settings.setHistoryEnabled(true)
    #expect(await repository.storedTexts() == ["Before turning off"])
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "After turning on", language: .english, source: .text))
    #expect(await repository.storedTexts() == ["After turning on", "Before turning off"])
  }

  @Test func disabledModeStillAllowsDeleteAndClear() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "One", language: .english, source: .text))
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Two", language: .english, source: .text))
    _ = try await settings.setHistoryEnabled(false)

    let entries = try await repository.allHistoryEntries()
    try await repository.deleteHistoryEntry(id: entries[0].id)
    #expect(try await repository.allHistoryEntries().map(\.text) == ["One"])
    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
  }
}

@Suite("SettingsRepository fake contract")
struct SettingsRepositoryContractTests {
  @Test func freshInstallDefaults() async throws {
    let repository = FakeSettingsRepository()
    #expect(try await repository.settings() == LocalDataFixtures.defaultSettings)
    #expect(try await repository.isHistoryEnabled())
    #expect(try await repository.profileBasics() == LocalDataFixtures.defaultSettings.profile)
  }

  @Test func historyFlagToggleAndNoOp() async throws {
    let repository = FakeSettingsRepository()
    let turnedOff = try await repository.setHistoryEnabled(false)
    #expect(!turnedOff.isHistoryEnabled)
    #expect(turnedOff.profile == LocalDataFixtures.defaultSettings.profile)
    #expect(await repository.writeCount == 1)

    let repeated = try await repository.setHistoryEnabled(false)
    #expect(repeated == turnedOff)
    #expect(await repository.writeCount == 1)
  }

  @Test func profileBasicsWriteValidateAndNoOp() async throws {
    let repository = FakeSettingsRepository()
    let profile = ProfileBasics(
      displayName: " Ana ", primaryLanguage: .brazilianPortuguese)
    let written = try await repository.setProfileBasics(profile)
    #expect(written.profile == profile)
    #expect(written.profile.displayName == " Ana ")
    #expect(written.isHistoryEnabled)

    let repeated = try await repository.setProfileBasics(profile)
    #expect(repeated == written)
    #expect(await repository.writeCount == 1)

    await expectRepositoryError(.emptyText) {
      try await repository.setProfileBasics(
        ProfileBasics(displayName: "  ", primaryLanguage: .english))
    }
    await expectRepositoryError(.textTooLong(limit: 100)) {
      try await repository.setProfileBasics(
        ProfileBasics(
          displayName: String(repeating: "a", count: 101), primaryLanguage: .english))
    }
    #expect(try await repository.profileBasics() == profile)
  }
}
