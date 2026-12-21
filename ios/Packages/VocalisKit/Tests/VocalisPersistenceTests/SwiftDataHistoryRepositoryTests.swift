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

  @Test func damagedRowSurfacesAsCorruptedStore() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = ModelContext(container)
    let record = VocalisSchemaV1.HistoryRecord(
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
