import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// V3-T08: deleting one history entry, clearing all, saving an utterance as a
/// phrase, and the persistence, atomicity, disabled-mode and seeded-data
/// behavior around them.
@Suite("V3-T08 history management")
struct HistoryManagementTests {
  /// Appends `texts` in order and returns the stored entries oldest first.
  private func seedHistory(
    _ texts: [String],
    in repository: SwiftDataRepository,
    language: LanguageTag = .english,
    source: UtteranceSource = .text
  ) async throws -> [HistoryEntry] {
    var entries: [HistoryEntry] = []
    for text in texts {
      let result = try await repository.appendHistoryEntry(
        HistoryDraft(text: text, language: language, source: source))
      entries.append(try #require(result.entry))
    }
    return entries
  }

  @Test func deleteSingleEntryKeepsTheRestAndPersistsAcrossRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let repository = makeRepository(container: container)
    let entries = try await seedHistory(
      ["First entry", "Second entry", "Third entry"], in: repository)

    try await repository.deleteHistoryEntry(id: entries[1].id)
    #expect(try await repository.allHistoryEntries() == [entries[2], entries[0]])
    #expect(try await repository.searchHistory("second") == [])
    #expect(try storedHistoryCount(in: container) == 2)

    let reopenedContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopened = makeRepository(container: reopenedContainer)
    #expect(try await reopened.allHistoryEntries() == [entries[2], entries[0]])
    #expect(try storedHistoryCount(in: reopenedContainer) == 2)
  }

  @Test func clearAllRemovesEveryEntryAndPersistsAcrossRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    _ = try await seedHistory(["One", "Two", "Three"], in: repository)

    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(try storedHistoryCount(in: container) == 0)
    let savesAfterClear = probe.saveCount
    try await repository.clearHistory()
    #expect(probe.saveCount == savesAfterClear)

    let reopenedContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopened = makeRepository(container: reopenedContainer)
    #expect(try await reopened.allHistoryEntries().isEmpty)
  }

  @Test func saveUtteranceAsPhraseAddsItToTheBankAndKeepsHistory() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let repository = makeRepository(container: container)
    let entries = try await seedHistory(
      ["Você pode repetir, por favor?"],
      in: repository,
      language: .brazilianPortuguese,
      source: .speech
    )
    let entry = entries[0]

    let phrase = try await repository.savePhrase(from: entry, isFavorite: true)
    #expect(phrase.text == entry.text)
    #expect(phrase.language == entry.language)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.source == PhraseSaveSource.savedFromUtterance)
    #expect(phrase.isFavorite)
    #expect(try await repository.allPhrases() == [phrase])
    #expect(try await repository.favoritePhrases() == [phrase])
    #expect(try await repository.searchPhrases("voce") == [phrase])
    #expect(try await repository.allHistoryEntries() == [entry])

    let reopenedContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopened = makeRepository(container: reopenedContainer)
    #expect(try await reopened.allPhrases() == [phrase])
    #expect(try await reopened.allHistoryEntries() == [entry])
  }

  @Test func savedPhraseCanBeDeletedAndUndoneInSession() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let entries = try await seedHistory(["Save me"], in: repository)
    let phrase = try await repository.savePhrase(from: entries[0])

    let deletion = try await repository.deletePhrase(id: phrase.id)
    #expect(try await repository.allPhrases().isEmpty)

    let restored = try await repository.undoPhraseDeletion(deletion)
    #expect(restored == phrase)
    #expect(try await repository.allPhrases() == [phrase])
    await expectError(.undoUnavailable) {
      try await repository.undoPhraseDeletion(deletion)
    }
  }

  @Test func failedSaveRollsBackHistoryDeleteAndClear() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let entries = try await seedHistory(["One", "Two"], in: repository)
    let before = try await repository.allHistoryEntries()
    #expect(before == [entries[1], entries[0]])

    probe.failSaves(true)
    await expectError(.storageFailure) {
      try await repository.deleteHistoryEntry(id: before[0].id)
    }
    #expect(try await repository.allHistoryEntries() == before)
    await expectError(.storageFailure) {
      try await repository.clearHistory()
    }
    #expect(try await repository.allHistoryEntries() == before)
    #expect(try storedHistoryCount(in: container) == 2)

    probe.failSaves(false)
    try await repository.deleteHistoryEntry(id: before[0].id)
    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
  }

  @Test func failedSaveRollsBackSaveAsPhrase() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let entries = try await seedHistory(["Save me"], in: repository)
    let entry = entries[0]

    probe.failSaves(true)
    await expectError(.storageFailure) {
      try await repository.savePhrase(from: entry)
    }
    #expect(try await repository.allPhrases().isEmpty)
    #expect(try storedPhraseCount(in: container) == 0)
    #expect(try await repository.allHistoryEntries() == [entry])

    probe.failSaves(false)
    let phrase = try await repository.savePhrase(from: entry)
    #expect(phrase.source == .savedFromUtterance)
    #expect(try storedPhraseCount(in: container) == 1)
  }

  @Test func disabledHistoryKeepsManagementOperationsWorking() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let entries = try await seedHistory(["One", "Two", "Three"], in: repository)
    _ = try await repository.setHistoryEnabled(false)

    // Entries recorded before the switch stay visible and searchable.
    #expect(try await repository.allHistoryEntries().count == 3)
    #expect(try await repository.searchHistory("two") == [entries[1]])

    // Saving an existing utterance as a phrase is not gated by the switch.
    let saved = try await repository.savePhrase(from: entries[0])
    try await repository.deleteHistoryEntry(id: entries[1].id)
    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(try await repository.allPhrases() == [saved])

    // Appends stay refused and leave the saved phrase untouched.
    let refused = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Never stored", language: .english, source: .text))
    #expect(refused == .historyDisabled)
    #expect(try await repository.allPhrases() == [saved])
    #expect(try storedHistoryCount(in: container) == 0)
  }

  @Test func seededHistorySupportsSearchDeleteClearAndSaveAsPhrase() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let entries = try await seedHistory(
      ["Bom dia", "Good morning", "Você pode repetir?"],
      in: repository,
      language: .brazilianPortuguese,
      source: .speech
    )

    let matches = try await repository.searchHistory("voce")
    #expect(matches == [entries[2]])

    let saved = try await repository.savePhrase(from: entries[2])
    #expect(saved.text == entries[2].text)
    #expect(saved.source == .savedFromUtterance)

    try await repository.deleteHistoryEntry(id: entries[1].id)
    #expect(try await repository.allHistoryEntries() == [entries[2], entries[0]])

    try await repository.clearHistory()
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(try await repository.allPhrases() == [saved])
  }
}
