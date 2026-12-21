import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// Proves the atomic write rule (NFR-014): one save per mutation, no save for
/// no-ops, and full rollback when that save fails.
@Suite("SwiftDataRepository atomic writes")
struct SwiftDataRepositoryAtomicityTests {
  @Test func oneSavePerMutationAndNoneForNoOps() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)

    let phrase = try await repository.addPhrase(LocalDataFixtures.englishContent)
    #expect(probe.saveCount == 1)

    _ = try await repository.updatePhrase(id: phrase.id, with: phrase.content)
    #expect(probe.saveCount == 1)

    let favorite = try await repository.favoritePhrase(id: phrase.id)
    #expect(probe.saveCount == 2)

    _ = try await repository.setFavorite(true, forPhraseID: phrase.id)
    #expect(probe.saveCount == 2)

    let deletion = try await repository.deletePhrase(id: phrase.id)
    #expect(probe.saveCount == 3)

    _ = try await repository.undoPhraseDeletion(deletion)
    #expect(probe.saveCount == 4)

    _ = try await repository.settings()
    try await repository.clearHistory()
    #expect(probe.saveCount == 4)
    #expect(favorite.isFavorite)
  }

  @Test func failedSaveRollsBackPhraseAdd() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    probe.failSaves(true)

    await expectError(.storageFailure) {
      try await repository.addPhrase(LocalDataFixtures.englishContent)
    }
    #expect(try storedPhraseCount(in: container) == 0)

    probe.failSaves(false)
    _ = try await repository.addPhrase(LocalDataFixtures.englishContent)
    #expect(try storedPhraseCount(in: container) == 1)
  }

  @Test func failedSaveRollsBackHistoryAppendAndRetentionTrim() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, retentionLimit: 2, probe: probe)
    for index in 0..<2 {
      _ = try await repository.appendHistoryEntry(
        HistoryDraft(text: "Entry \(index)", language: .english, source: .text))
    }
    let before = try await repository.allHistoryEntries()
    #expect(before.count == 2)

    probe.failSaves(true)
    await expectError(.storageFailure) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: "Entry 2", language: .english, source: .text))
    }
    let afterFailure = try await repository.allHistoryEntries()
    #expect(afterFailure == before)
    #expect(try storedHistoryCount(in: container) == 2)

    probe.failSaves(false)
    let result = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Entry 2", language: .english, source: .text))
    #expect(result.entry != nil)
    #expect(try storedHistoryCount(in: container) == 2)
  }

  @Test func failedSaveKeepsSettingsUnchanged() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let before = try await repository.settings()

    probe.failSaves(true)
    await expectError(.storageFailure) {
      try await repository.setHistoryEnabled(false)
    }
    await expectError(.storageFailure) {
      try await repository.setProfileBasics(
        ProfileBasics(displayName: "Alex", primaryLanguage: .brazilianPortuguese))
    }
    let after = try await repository.settings()
    #expect(after == before)
    #expect(try storedSettings(in: container) == nil)
  }

  @Test func failedUndoSaveKeepsTokenValid() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let phrase = try await repository.addPhrase(LocalDataFixtures.englishContent)
    let deletion = try await repository.deletePhrase(id: phrase.id)

    probe.failSaves(true)
    await expectError(.storageFailure) {
      try await repository.undoPhraseDeletion(deletion)
    }
    #expect(try storedPhraseCount(in: container) == 0)

    probe.failSaves(false)
    let restored = try await repository.undoPhraseDeletion(deletion)
    #expect(restored == phrase)
    #expect(try storedPhraseCount(in: container) == 1)
  }
}
