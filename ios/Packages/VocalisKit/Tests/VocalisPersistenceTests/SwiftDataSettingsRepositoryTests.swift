import Foundation
import SwiftData
import Testing
import VocalisContracts

@testable import VocalisPersistence

@Suite("SwiftDataRepository settings")
struct SwiftDataSettingsRepositoryTests {
  @Test func freshInstallReturnsDefaultsWithoutWriting() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(
      container: container,
      primaryLanguage: .brazilianPortuguese,
      probe: probe
    )

    let settings = try await repository.settings()
    #expect(settings == AppSettings.defaults(primaryLanguage: .brazilianPortuguese))
    #expect(settings.isHistoryEnabled)
    #expect(settings.profile.displayName == nil)
    #expect(probe.saveCount == 0)
    #expect(try storedSettings(in: container) == nil)
  }

  @Test func historyFlagTogglePersistsAndNoOpWritesNothing() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)

    let disabled = try await repository.setHistoryEnabled(false)
    #expect(!disabled.isHistoryEnabled)
    #expect(probe.saveCount == 1)

    let again = try await repository.setHistoryEnabled(false)
    #expect(again == disabled)
    #expect(probe.saveCount == 1)

    let reopened = makeRepository(container: container)
    let persisted = try await reopened.settings()
    #expect(persisted == disabled)
  }

  @Test func profileBasicsWriteValidateAndNoOp() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let profile = ProfileBasics(displayName: "Alex", primaryLanguage: .brazilianPortuguese)

    let saved = try await repository.setProfileBasics(profile)
    #expect(saved.profile == profile)
    #expect(saved.isHistoryEnabled)
    #expect(probe.saveCount == 1)

    let again = try await repository.setProfileBasics(profile)
    #expect(again == saved)
    #expect(probe.saveCount == 1)

    let readBack = try await repository.profileBasics()
    #expect(readBack == profile)

    await expectError(.emptyText) {
      try await repository.setProfileBasics(
        ProfileBasics(displayName: " \n ", primaryLanguage: .english))
    }
    await expectError(.textTooLong(limit: ContentLimits.maximumDisplayNameLength)) {
      try await repository.setProfileBasics(
        ProfileBasics(
          displayName: String(repeating: "a", count: ContentLimits.maximumDisplayNameLength + 1),
          primaryLanguage: .english
        )
      )
    }
    #expect(probe.saveCount == 1)
  }

  @Test func historyFlagAndHistoryRepositoryShareOneStore() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    _ = try await repository.setHistoryEnabled(false)

    let result = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Not stored", language: .english, source: .text))
    #expect(result == .historyDisabled)
    #expect(try storedHistoryCount(in: container) == 0)
  }

  @Test func historyFlagPersistsAcrossFileStoreRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let disabled = try await repository.setHistoryEnabled(false)
    #expect(probe.saveCount == 1)

    let reopenedContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopened = makeRepository(container: reopenedContainer)
    let persisted = try await reopened.settings()
    #expect(persisted == disabled)
    #expect(!persisted.isHistoryEnabled)

    let repeated = try await reopened.setHistoryEnabled(false)
    #expect(repeated == disabled)
  }

  @Test func damagedSettingsRowSurfacesAsCorruptedStore() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = ModelContext(container)
    let record = VocalisSchemaV2.SettingsRecord(
      settings: AppSettings.defaults(primaryLanguage: .english))
    record.primaryLanguageRaw = "not a language"
    context.insert(record)
    try context.save()
    let repository = makeRepository(container: container)

    await expectError(.storeCorrupted) {
      try await repository.settings()
    }
  }
}
