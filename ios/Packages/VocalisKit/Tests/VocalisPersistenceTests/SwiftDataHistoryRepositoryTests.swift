import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("SwiftDataRepository history")
struct SwiftDataHistoryRepositoryTests {
  @Test func appendListsNewestFirstAndSearchesIgnoringDiacritics() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)

    let firstResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Hello there", language: .english, source: .text))
    let secondResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Você pode repetir?", language: .brazilianPortuguese, source: .speech))
    let first = try #require(firstResult.entry)
    let second = try #require(secondResult.entry)

    let all = try await repository.allHistoryEntries()
    #expect(all == [second, first])
    let matches = try await repository.searchHistory("voce")
    #expect(matches == [second])
    let noMatches = try await repository.searchHistory("missing")
    #expect(noMatches == [])
  }

  @Test func spokenAtBecomesCreatedAtAndDoesNotAdvanceTheClock() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let spokenAt = LocalDataFixtures.referenceDate.addingTimeInterval(-120)

    let explicitResult = try await repository.appendHistoryEntry(
      HistoryDraft(
        text: "Spoken earlier",
        language: .english,
        source: .phraseBank,
        spokenAt: spokenAt
      ))
    let explicit = try #require(explicitResult.entry)
    #expect(explicit.createdAt == spokenAt)
    #expect(explicit.source == .phraseBank)

    let implicitResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Appended now", language: .english, source: .text))
    let implicit = try #require(implicitResult.entry)
    #expect(implicit.createdAt == LocalDataFixtures.referenceDate)

    let entries = try await repository.allHistoryEntries()
    #expect(entries == [implicit, explicit])
    #expect(try storedHistoryEntries(in: container) == entries)
  }

  @Test func disabledHistoryStoresNoTextButKeepsOldEntriesManageable() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let recordedResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Hello there", language: .english, source: .text))
    let recorded = try #require(recordedResult.entry)

    let settings = try await repository.setHistoryEnabled(false)
    #expect(!settings.isHistoryEnabled)

    let disabledResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Never stored", language: .english, source: .text))
    #expect(disabledResult == .historyDisabled)
    #expect(try storedHistoryTexts(in: container) == ["Hello there"])

    await expectError(.emptyText) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: " \n ", language: .english, source: .text))
    }

    let entriesWhileDisabled = try await repository.allHistoryEntries()
    #expect(entriesWhileDisabled == [recorded])
    try await repository.deleteHistoryEntry(id: recorded.id)
    try await repository.clearHistory()

    _ = try await repository.setHistoryEnabled(true)
    let afterReenable = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Fresh start", language: .english, source: .text))
    #expect(afterReenable.entry != nil)
    let entries = try await repository.allHistoryEntries()
    #expect(entries.count == 1)
    #expect(entries.first?.text == "Fresh start")
  }

  @Test func deleteSingleEntryAndClear() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let firstResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "One", language: .english, source: .text))
    let first = try #require(firstResult.entry)
    let secondResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Two", language: .english, source: .text))
    let second = try #require(secondResult.entry)

    try await repository.deleteHistoryEntry(id: first.id)
    let remaining = try await repository.allHistoryEntries()
    #expect(remaining == [second])
    await expectError(.notFound(id: first.id)) {
      try await repository.deleteHistoryEntry(id: first.id)
    }

    try await repository.clearHistory()
    let empty = try await repository.allHistoryEntries()
    #expect(empty == [])
  }

  @Test func retentionDropsOldestEntriesInTheSameWrite() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, retentionLimit: 3, probe: probe)

    var recorded: [HistoryEntry] = []
    for index in 0..<5 {
      let result = try await repository.appendHistoryEntry(
        HistoryDraft(text: "Entry \(index)", language: .english, source: .text))
      recorded.append(try #require(result.entry))
    }

    let stored = try await repository.allHistoryEntries()
    #expect(stored == Array(recorded.suffix(3).reversed()))
    #expect(stored.map(\.text) == ["Entry 4", "Entry 3", "Entry 2"])
    #expect(probe.saveCount == 5)
  }

  @Test func clearingEmptyHistoryIsANoOpThatDoesNotSave() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)

    try await repository.clearHistory()
    #expect(probe.saveCount == 0)
  }

  @Test func retentionLimitIsClampedToAtLeastOne() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container, retentionLimit: 0)
    #expect(repository.historyRetentionLimit == 1)
    #expect(repository.origin == .live)
  }

  @Test func fileStoreKeepsHistoryAcrossRelaunchAndDeletesDurably() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = makeRepository(container: firstContainer)
    let firstResult = try await firstRepository.appendHistoryEntry(
      HistoryDraft(text: "First entry", language: .english, source: .text))
    let first = try #require(firstResult.entry)
    let secondResult = try await firstRepository.appendHistoryEntry(
      HistoryDraft(text: "Segunda entrada", language: .brazilianPortuguese, source: .speech))
    let second = try #require(secondResult.entry)
    try await firstRepository.deleteHistoryEntry(id: first.id)

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = makeRepository(container: secondContainer)
    #expect(try await secondRepository.allHistoryEntries() == [second])

    try await secondRepository.deleteHistoryEntry(id: second.id)
    let thirdContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let thirdRepository = makeRepository(container: thirdContainer)
    #expect(try await thirdRepository.allHistoryEntries().isEmpty)
  }

  @Test func fileStoreDisabledHistoryStoresNoTextAnywhereAndReenablesClean() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)
    let keptText = "Kept entry"
    let refusedText = "Never stored secret"
    let anotherRefusedText = "Another secret"

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let probe = TestStoreProbe()
    let repository = makeRepository(container: firstContainer, probe: probe)
    let keptResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: keptText, language: .english, source: .text))
    let kept = try #require(keptResult.entry)
    _ = try await repository.setHistoryEnabled(false)
    let savesBeforeDisabledAppends = probe.saveCount

    let refused = try await repository.appendHistoryEntry(
      HistoryDraft(text: refusedText, language: .english, source: .speech))
    #expect(refused == .historyDisabled)
    let anotherRefused = try await repository.appendHistoryEntry(
      HistoryDraft(text: anotherRefusedText, language: .english, source: .text))
    #expect(anotherRefused == .historyDisabled)
    #expect(probe.saveCount == savesBeforeDisabledAppends)

    #expect(try storedHistoryTexts(in: firstContainer) == [keptText])
    #expect(try storedSettings(in: firstContainer)?.isHistoryEnabled == false)
    let bytesWhileDisabled = try storeDirectoryBytes(at: directory)
    // Positive control: the scan sees text that was stored.
    #expect(containsUTF8(keptText, in: bytesWhileDisabled))
    #expect(!containsUTF8(refusedText, in: bytesWhileDisabled))
    #expect(!containsUTF8(anotherRefusedText, in: bytesWhileDisabled))

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = makeRepository(container: secondContainer)
    let settingsAfterRelaunch = try await secondRepository.settings()
    #expect(!settingsAfterRelaunch.isHistoryEnabled)
    #expect(try await secondRepository.allHistoryEntries() == [kept])

    // Deleting and clearing keep working while history is off.
    try await secondRepository.deleteHistoryEntry(id: kept.id)
    let thirdContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let thirdRepository = makeRepository(container: thirdContainer)
    #expect(try await thirdRepository.allHistoryEntries().isEmpty)

    _ = try await thirdRepository.setHistoryEnabled(true)
    let freshResult = try await thirdRepository.appendHistoryEntry(
      HistoryDraft(text: "Fresh start", language: .english, source: .text))
    #expect(freshResult.entry != nil)
    #expect(try await thirdRepository.allHistoryEntries().map(\.text) == ["Fresh start"])
  }

  @Test func reenablingHistoryShowsNoPhantomEntriesFromDisabledPeriod() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let keptResult = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Kept entry", language: .english, source: .text))
    let kept = try #require(keptResult.entry)

    _ = try await repository.setHistoryEnabled(false)
    for text in ["Phantom one", "Phantom two"] {
      let refused = try await repository.appendHistoryEntry(
        HistoryDraft(text: text, language: .english, source: .text))
      #expect(refused == .historyDisabled)
    }

    _ = try await repository.setHistoryEnabled(true)
    #expect(try await repository.allHistoryEntries() == [kept])

    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Fresh start", language: .english, source: .text))
    #expect(try await repository.allHistoryEntries().map(\.text) == ["Fresh start", "Kept entry"])
    #expect(try storedHistoryCount(in: container) == 2)
  }

  @Test func fileStoreRetentionLimitTrimsDurably() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, retentionLimit: 2, probe: probe)
    for text in ["One", "Two", "Three"] {
      _ = try await repository.appendHistoryEntry(
        HistoryDraft(text: text, language: .english, source: .text))
    }
    #expect(try storedHistoryTexts(in: container) == ["Three", "Two"])

    let reopenedContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopened = makeRepository(container: reopenedContainer, retentionLimit: 2, probe: probe)
    #expect(try await reopened.allHistoryEntries().map(\.text) == ["Three", "Two"])
    _ = try await reopened.appendHistoryEntry(
      HistoryDraft(text: "Four", language: .english, source: .text))
    #expect(try await reopened.allHistoryEntries().map(\.text) == ["Four", "Three"])
  }

  @Test func saveAsPhraseWorksForExistingEntryWhileHistoryIsDisabled() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let result = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Save me", language: .brazilianPortuguese, source: .speech))
    let entry = try #require(result.entry)
    _ = try await repository.setHistoryEnabled(false)

    let phrase = try await repository.savePhrase(from: entry, isFavorite: true)
    #expect(phrase.text == entry.text)
    #expect(phrase.language == entry.language)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.isFavorite)
    #expect(try await repository.allPhrases() == [phrase])
    #expect(try await repository.allHistoryEntries() == [entry])
  }

  @Test func damagedRowSurfacesAsCorruptedStore() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = ModelContext(container)
    let record = VocalisSchemaV2.HistoryRecord(
      entry: HistoryEntry(
        id: UUID(),
        text: "Damaged",
        language: .english,
        source: .text,
        createdAt: LocalDataFixtures.referenceDate
      )
    )
    record.languageRaw = "not a language"
    context.insert(record)
    try context.save()
    let repository = makeRepository(container: container)

    await expectError(.storeCorrupted) {
      try await repository.allHistoryEntries()
    }
  }
}
