import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisPersistence
import VocalisTestSupport

@Suite("VocalisPersistence v1 schema and migration")
@MainActor
struct VocalisPersistenceSchemaTests {
  @Test func freshInMemoryStoreIsStampedV1AndEmpty() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()

    #expect(try PersistenceStoreFactory.storedVersion(in: container) == .initial)
    #expect(PersistenceStoreFactory.currentSchemaVersion == DataSchemaVersion.initial)
    let phraseCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV1.PhraseRecord>()
    )
    let historyCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV1.HistoryRecord>()
    )
    #expect(phraseCount == 0)
    #expect(historyCount == 0)
    let settingsCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV1.SettingsRecord>()
    )
    #expect(settingsCount == 0)
    let stampCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV1.SchemaVersionRecord>()
    )
    #expect(stampCount == 1)
  }

  @Test func migrationPlanRegistersOnlyV1WithNoStages() {
    #expect(VocalisSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
    #expect(
      VocalisMigrationPlan.schemas.map { ObjectIdentifier($0) }
        == [ObjectIdentifier(VocalisSchemaV1.self)]
    )
    #expect(VocalisMigrationPlan.stages.isEmpty)
    #expect(PersistenceStoreFactory.currentSchemaVersion.rawValue == 1)
  }

  @Test func validateStoredVersionAcceptsCurrentAndRejectsNewer() throws {
    let newer = try #require(DataSchemaVersion(rawValue: 999))

    try PersistenceStoreFactory.validateStoredVersion(.initial)
    #expect(throws: RepositoryError.schemaTooNew(stored: newer, supported: .initial)) {
      try PersistenceStoreFactory.validateStoredVersion(newer)
    }
  }

  @Test func phraseRoundTripPreservesContractSnapshots() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    // pt-BR seeded favorite with diacritics (fixture 3) and an authored
    // English phrase with several tags, in list order.
    let portuguese = LocalDataFixtures.starterPhrases[2]
    let authored = PhraseItem(
      id: LocalDataFixtures.fixtureID(42),
      text: "  Water, please.  ",
      language: .english,
      tags: ["needs", "polite"],
      isFavorite: false,
      source: .authored,
      createdAt: LocalDataFixtures.referenceDate,
      updatedAt: LocalDataFixtures.referenceDate.addingTimeInterval(60)
    )
    context.insert(VocalisSchemaV1.PhraseRecord(item: authored))
    context.insert(VocalisSchemaV1.PhraseRecord(item: portuguese))
    try context.save()

    let fetched = try fetchedPhrases(in: container)
    #expect(fetched == [portuguese, authored].sorted(by: PhraseItem.precedesInList))
  }

  @Test func historyAndSettingsRoundTrip() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(7),
      text: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      source: .text,
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(30)
    )
    let settings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: "Alex", primaryLanguage: .brazilianPortuguese)
    )
    context.insert(VocalisSchemaV1.HistoryRecord(entry: entry))
    context.insert(VocalisSchemaV1.SettingsRecord(settings: settings))
    try context.save()

    let historyRecords = try context.fetch(FetchDescriptor<VocalisSchemaV1.HistoryRecord>())
    #expect(historyRecords.map(\.historyEntry) == [entry])

    let settingsRecords = try context.fetch(FetchDescriptor<VocalisSchemaV1.SettingsRecord>())
    #expect(settingsRecords.map(\.appSettings) == [settings])
    #expect(settingsRecords.first?.id == VocalisSchemaV1.SettingsRecord.singletonID)
  }

  @Test func invalidStoredRawValuesMapToNilInsteadOfDefaults() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    let record = VocalisSchemaV1.PhraseRecord(item: LocalDataFixtures.starterPhrases[0])
    record.languageRaw = "not a language"
    let settingsRecord = VocalisSchemaV1.SettingsRecord(settings: LocalDataFixtures.defaultSettings)
    settingsRecord.primaryLanguageRaw = "not a language"
    context.insert(record)
    context.insert(settingsRecord)
    try context.save()

    let phrases = try context.fetch(FetchDescriptor<VocalisSchemaV1.PhraseRecord>())
    #expect(phrases.first?.phraseItem == nil)
    let settings = try context.fetch(FetchDescriptor<VocalisSchemaV1.SettingsRecord>())
    #expect(settings.first?.appSettings == nil)
  }

  @Test func fileStoreReopenIsIdempotentAndPreservesData() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }

    let phraseID = try populateStore(at: storeURL)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)

    #expect(try PersistenceStoreFactory.storedVersion(in: container) == .initial)
    let stampCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV1.SchemaVersionRecord>()
    )
    #expect(stampCount == 1)
    #expect(try fetchedPhrases(in: container).map(\.id) == [phraseID])

    // A second factory open migrates nothing and stamps nothing new.
    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    #expect(try PersistenceStoreFactory.storedVersion(in: secondContainer) == .initial)
    #expect(try fetchedPhrases(in: secondContainer).map(\.id) == [phraseID])
  }

  @Test func newerStampIsRejectedAndStoreLeftUntouched() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    let newer = try #require(DataSchemaVersion(rawValue: 999))
    try rewriteStamp(at: storeURL, versionRawValue: 999)

    #expect(throws: RepositoryError.schemaTooNew(stored: newer, supported: .initial)) {
      try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    }
    #expect(try rawStampValue(at: storeURL) == 999)
  }

  @Test func corruptZeroStampIsRejectedAndStoreLeftUntouched() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    try rewriteStamp(at: storeURL, versionRawValue: 0)

    #expect(throws: RepositoryError.storeCorrupted) {
      try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    }
    #expect(try rawStampValue(at: storeURL) == 0)
  }

  @Test func duplicateStampIsRejectedAsCorrupted() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    _ = try populateStore(at: storeURL)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    container.mainContext.insert(
      VocalisSchemaV1.SchemaVersionRecord(version: .initial)
    )
    try container.mainContext.save()

    #expect(throws: RepositoryError.storeCorrupted) {
      try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    }
  }

  private func fetchedPhrases(
    in container: ModelContainer
  ) throws -> [PhraseItem] {
    let records = try container.mainContext.fetch(
      FetchDescriptor<VocalisSchemaV1.PhraseRecord>()
    )
    return records.compactMap(\.phraseItem).sorted(by: PhraseItem.precedesInList)
  }

  private func populateStore(at storeURL: URL) throws -> UUID {
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let phrase = LocalDataFixtures.starterPhrases[0]
    container.mainContext.insert(VocalisSchemaV1.PhraseRecord(item: phrase))
    try container.mainContext.save()
    return phrase.id
  }

  private func rewriteStamp(at storeURL: URL, versionRawValue: Int) throws {
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let records = try container.mainContext.fetch(
      FetchDescriptor<VocalisSchemaV1.SchemaVersionRecord>()
    )
    let record = try #require(records.first)
    #expect(records.count == 1)
    record.versionRaw = versionRawValue
    try container.mainContext.save()
  }

  private func rawStampValue(at storeURL: URL) throws -> Int? {
    let container = try ModelContainer(
      for: PersistenceStoreFactory.currentSchema,
      configurations: [
        ModelConfiguration(schema: PersistenceStoreFactory.currentSchema, url: storeURL)
      ]
    )
    let records = try container.mainContext.fetch(
      FetchDescriptor<VocalisSchemaV1.SchemaVersionRecord>()
    )
    return records.first?.versionRaw
  }

  private func makeStoreURL() -> URL {
    FileManager.default.temporaryDirectory.appending(
      path: "vocalis-v2t03-\(UUID().uuidString).store",
      directoryHint: .notDirectory
    )
  }

  private func removeStore(at storeURL: URL) {
    for suffix in ["", "-wal", "-shm"] {
      try? FileManager.default.removeItem(atPath: storeURL.path + suffix)
    }
  }
}
