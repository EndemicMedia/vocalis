import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisPersistence
import VocalisTestSupport

@Suite("VocalisPersistence schema and migration")
@MainActor
struct VocalisPersistenceSchemaTests {
  @Test func freshInMemoryStoreIsStampedV3AndEmpty() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()

    #expect(try PersistenceStoreFactory.storedVersion(in: container) == .initial.next.next)
    #expect(PersistenceStoreFactory.currentSchemaVersion == DataSchemaVersion.initial.next.next)
    let phraseCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.PhraseRecord>()
    )
    let historyCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV3.HistoryRecord>()
    )
    #expect(phraseCount == 0)
    #expect(historyCount == 0)
    let settingsCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.SettingsRecord>()
    )
    #expect(settingsCount == 0)
    let stampCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.SchemaVersionRecord>()
    )
    #expect(stampCount == 1)
    let activityCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.ExpansionActivityRecord>()
    )
    #expect(activityCount == 0)
    let feedbackCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.CandidateFeedbackRecord>()
    )
    #expect(feedbackCount == 0)
  }

  @Test func migrationPlanRegistersEveryVersionWithOneStagePerStep() {
    #expect(VocalisSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
    #expect(VocalisSchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
    #expect(
      VocalisMigrationPlan.schemas.map { ObjectIdentifier($0) }
        == [
          ObjectIdentifier(VocalisSchemaV1.self), ObjectIdentifier(VocalisSchemaV2.self),
          ObjectIdentifier(VocalisSchemaV3.self),
        ]
    )
    #expect(VocalisSchemaV3.versionIdentifier == Schema.Version(3, 0, 0))
    #expect(VocalisMigrationPlan.stages.count == 2)
    #expect(PersistenceStoreFactory.currentSchemaVersion.rawValue == 3)
  }

  @Test func validateStoredVersionAcceptsKnownAndRejectsNewer() throws {
    let newer = try #require(DataSchemaVersion(rawValue: 999))

    try PersistenceStoreFactory.validateStoredVersion(.initial)
    try PersistenceStoreFactory.validateStoredVersion(PersistenceStoreFactory.currentSchemaVersion)
    #expect(
      throws: RepositoryError.schemaTooNew(
        stored: newer, supported: PersistenceStoreFactory.currentSchemaVersion)
    ) {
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
    context.insert(VocalisSchemaV2.PhraseRecord(item: authored))
    context.insert(VocalisSchemaV2.PhraseRecord(item: portuguese))
    try context.save()

    let fetched = try fetchedPhrases(in: container)
    #expect(fetched == [portuguese, authored].sorted(by: PhraseItem.precedesInList))
  }

  @Test func historyAndSettingsRoundTripIncludingV4Fields() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    let model = LLMModelMetadata(
      id: "qwen3-1.7b-4bit",
      displayName: "Qwen3 1.7B",
      version: "1.0",
      quantization: "4-bit",
      runtimeIdentifier: "mlx-swift",
      contextWindowTokens: 32_768
    )
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(7),
      text: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      source: .text,
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(30),
      inputText: "voce pode repetir",
      modelMetadata: .localLLM(model),
      isUserAuthored: true,
      styleName: "Friendly"
    )
    let settings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: "Alex", primaryLanguage: .brazilianPortuguese)
    )
    context.insert(VocalisSchemaV3.HistoryRecord(entry: entry))
    context.insert(VocalisSchemaV2.SettingsRecord(settings: settings))
    try context.save()

    let historyRecords = try context.fetch(FetchDescriptor<VocalisSchemaV3.HistoryRecord>())
    #expect(historyRecords.map(\.historyEntry) == [entry])

    let settingsRecords = try context.fetch(FetchDescriptor<VocalisSchemaV2.SettingsRecord>())
    #expect(settingsRecords.map(\.appSettings) == [settings])
    #expect(settingsRecords.first?.id == VocalisSchemaV2.SettingsRecord.singletonID)
  }

  @Test func v3HistoryRowWithoutV4ColumnsReadsBackDefaults() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    let legacy = HistoryEntry(
      id: LocalDataFixtures.fixtureID(8),
      text: "Legacy entry",
      language: .english,
      source: .phraseBank,
      createdAt: LocalDataFixtures.referenceDate
    )
    let record = VocalisSchemaV3.HistoryRecord(entry: legacy)
    // Simulate a row migrated from v1: the V4 columns are still nil/false.
    record.inputText = nil
    record.modelID = nil
    record.modelDisplayName = nil
    record.modelVersion = nil
    record.modelQuantization = nil
    record.modelRuntimeIdentifier = nil
    record.modelContextWindowTokens = nil
    record.isUserAuthored = false
    record.styleName = nil
    context.insert(record)
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<VocalisSchemaV3.HistoryRecord>())
    #expect(fetched.first?.historyEntry == legacy)
  }

  @Test func invalidStoredRawValuesMapToNilInsteadOfDefaults() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = container.mainContext
    let record = VocalisSchemaV2.PhraseRecord(item: LocalDataFixtures.starterPhrases[0])
    record.languageRaw = "not a language"
    let settingsRecord = VocalisSchemaV2.SettingsRecord(settings: LocalDataFixtures.defaultSettings)
    settingsRecord.primaryLanguageRaw = "not a language"
    context.insert(record)
    context.insert(settingsRecord)
    try context.save()

    let phrases = try context.fetch(FetchDescriptor<VocalisSchemaV2.PhraseRecord>())
    #expect(phrases.first?.phraseItem == nil)
    let settings = try context.fetch(FetchDescriptor<VocalisSchemaV2.SettingsRecord>())
    #expect(settings.first?.appSettings == nil)
  }

  @Test func fileStoreReopenIsIdempotentAndPreservesData() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }

    let phraseID = try populateStore(at: storeURL)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)

    #expect(
      try PersistenceStoreFactory.storedVersion(in: container)
        == PersistenceStoreFactory.currentSchemaVersion
    )
    let stampCount = try container.mainContext.fetchCount(
      FetchDescriptor<VocalisSchemaV2.SchemaVersionRecord>()
    )
    #expect(stampCount == 1)
    #expect(try fetchedPhrases(in: container).map(\.id) == [phraseID])

    // A second factory open migrates nothing and stamps nothing new.
    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    #expect(
      try PersistenceStoreFactory.storedVersion(in: secondContainer)
        == PersistenceStoreFactory.currentSchemaVersion
    )
    #expect(try fetchedPhrases(in: secondContainer).map(\.id) == [phraseID])
  }

  @Test func v1StoreMigratesToCurrentKeepingEveryRowAndDefaultingNewFields() async throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    let legacy = try populateLegacyV1Store(at: storeURL)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    #expect(
      try PersistenceStoreFactory.storedVersion(in: container)
        == PersistenceStoreFactory.currentSchemaVersion
    )
    let repository = SwiftDataRepository(container: container, primaryLanguage: .english)

    // V3 history rows keep their V3 fields and read back the V4 defaults.
    let entries = try await repository.allHistoryEntries()
    #expect(entries == [legacy.history])
    #expect(entries.first?.modelMetadata == .notApplicable)
    #expect(entries.first?.inputText == nil)
    #expect(entries.first?.isUserAuthored == false)
    #expect(entries.first?.styleName == nil)

    // Phrases and settings survive the migration too.
    #expect(try await repository.allPhrases() == [legacy.phrase])
    #expect(try await repository.settings() == legacy.settings)

    // The migrated store accepts new V4 rows.
    let model = LLMModelMetadata(
      id: "qwen3-1.7b-4bit",
      displayName: "Qwen3 1.7B",
      version: "1.0"
    )
    let v4Entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(9),
      text: "Expanded text",
      language: .english,
      source: .text,
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(120),
      inputText: "short text",
      modelMetadata: .localLLM(model),
      isUserAuthored: true,
      styleName: "Concise"
    )
    let appended = try await repository.appendHistoryEntry(
      HistoryDraft(
        text: v4Entry.text,
        language: v4Entry.language,
        source: v4Entry.source,
        spokenAt: v4Entry.createdAt,
        inputText: v4Entry.inputText,
        modelMetadata: v4Entry.modelMetadata,
        isUserAuthored: v4Entry.isUserAuthored,
        styleName: v4Entry.styleName
      ))
    let appendedEntry = try #require(appended.entry)
    #expect(appendedEntry.text == v4Entry.text)
    #expect(appendedEntry.inputText == v4Entry.inputText)
    #expect(appendedEntry.modelMetadata == v4Entry.modelMetadata)
    #expect(appendedEntry.isUserAuthored == v4Entry.isUserAuthored)
    #expect(appendedEntry.styleName == v4Entry.styleName)

    let reopened = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let reopenedRepository = SwiftDataRepository(
      container: reopened, primaryLanguage: .english)
    #expect(
      try await reopenedRepository.allHistoryEntries() == [appendedEntry, legacy.history])
  }

  @Test func v2StoreMigratesToV3KeepingHistoryAsSinglePhrases() async throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    let id = LocalDataFixtures.fixtureID(71)
    let schema = Schema(versionedSchema: VocalisSchemaV2.self)
    do {
      let container = try ModelContainer(
        for: schema,
        configurations: [ModelConfiguration(schema: schema, url: storeURL)]
      )
      let context = ModelContext(container)
      context.insert(
        VocalisSchemaV2.HistoryRecord(
          entry: HistoryEntry(
            id: id, text: "Before conversations", language: .english, source: .text,
            createdAt: LocalDataFixtures.referenceDate, inputText: "before",
            isUserAuthored: true, styleName: "Concise")))
      context.insert(VocalisSchemaV2.SchemaVersionRecord(version: .initial.next))
      try context.save()
    }

    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let repository = SwiftDataRepository(container: container, primaryLanguage: .english)
    #expect(
      try PersistenceStoreFactory.storedVersion(in: container)
        == PersistenceStoreFactory.currentSchemaVersion
    )
    let entries = try await repository.allHistoryEntries()
    #expect(entries.map(\.id) == [id])
    #expect(entries.first?.inputText == "before")
    #expect(entries.first?.styleName == "Concise")
    #expect(entries.first?.conversationID == nil)
    #expect(entries.first?.speaker == .appVoice)
    #expect(entries.first?.heardText == nil)
    #expect(try await repository.conversations() == [])
  }

  @Test func newerStampIsRejectedAndStoreLeftUntouched() throws {
    let storeURL = makeStoreURL()
    defer { removeStore(at: storeURL) }
    let newer = try #require(DataSchemaVersion(rawValue: 999))
    try rewriteStamp(at: storeURL, versionRawValue: 999)

    #expect(
      throws: RepositoryError.schemaTooNew(
        stored: newer, supported: PersistenceStoreFactory.currentSchemaVersion)
    ) {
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
      VocalisSchemaV2.SchemaVersionRecord(
        version: PersistenceStoreFactory.currentSchemaVersion)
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
      FetchDescriptor<VocalisSchemaV2.PhraseRecord>()
    )
    return records.compactMap(\.phraseItem).sorted(by: PhraseItem.precedesInList)
  }

  private func populateStore(at storeURL: URL) throws -> UUID {
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let phrase = LocalDataFixtures.starterPhrases[0]
    container.mainContext.insert(VocalisSchemaV2.PhraseRecord(item: phrase))
    try container.mainContext.save()
    return phrase.id
  }

  /// Creates a store with the shipped v1 schema and V3-shaped rows, then
  /// releases the container so the factory can migrate the file.
  private func populateLegacyV1Store(
    at storeURL: URL
  ) throws -> (history: HistoryEntry, phrase: PhraseItem, settings: AppSettings) {
    let history = HistoryEntry(
      id: LocalDataFixtures.fixtureID(70),
      text: "Legacy history",
      language: .english,
      source: .phraseBank,
      createdAt: LocalDataFixtures.referenceDate
    )
    let phrase = LocalDataFixtures.starterPhrases[0]
    let settings = AppSettings(
      isHistoryEnabled: true,
      profile: ProfileBasics(displayName: "Legacy", primaryLanguage: .english)
    )
    let schema = Schema(versionedSchema: VocalisSchemaV1.self)
    do {
      let container = try ModelContainer(
        for: schema,
        configurations: [ModelConfiguration(schema: schema, url: storeURL)]
      )
      let context = ModelContext(container)
      context.insert(VocalisSchemaV1.HistoryRecord(entry: history))
      context.insert(VocalisSchemaV1.PhraseRecord(item: phrase))
      context.insert(VocalisSchemaV1.SettingsRecord(settings: settings))
      context.insert(VocalisSchemaV1.SchemaVersionRecord(version: .initial))
      try context.save()
    }
    return (history, phrase, settings)
  }

  private func rewriteStamp(at storeURL: URL, versionRawValue: Int) throws {
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let records = try container.mainContext.fetch(
      FetchDescriptor<VocalisSchemaV2.SchemaVersionRecord>()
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
      FetchDescriptor<VocalisSchemaV2.SchemaVersionRecord>()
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
