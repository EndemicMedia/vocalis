import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func expectRepositoryError<T>(
  _ expected: RepositoryError,
  _ operation: () throws -> T
) {
  do {
    _ = try operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as RepositoryError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

/// The Swift-built snapshot the v1/v2 store fixtures must migrate to.
private func expectedMigratedSnapshot() -> LocalDataSnapshot {
  let reference = LocalDataFixtures.referenceDate
  func phrase(
    _ index: UInt64, _ text: String, _ language: LanguageTag, _ tags: [String],
    _ favorite: Bool, _ offset: TimeInterval
  ) -> PhraseItem {
    let date = reference.addingTimeInterval(offset)
    return PhraseItem(
      id: LocalDataFixtures.fixtureID(index), text: text, language: language, tags: tags,
      isFavorite: favorite, source: .seeded, createdAt: date, updatedAt: date)
  }
  func entry(
    _ index: UInt64, _ text: String, _ language: LanguageTag,
    _ source: UtteranceSource, _ offset: TimeInterval
  ) -> HistoryEntry {
    HistoryEntry(
      id: LocalDataFixtures.fixtureID(index), text: text, language: language, source: source,
      createdAt: reference.addingTimeInterval(offset))
  }
  return LocalDataSnapshot(
    schemaVersion: FixtureSchemaMigrator.currentVersion,
    phrases: [
      phrase(1, "Hello!", .english, ["greeting"], true, -4),
      phrase(2, "Yes, thank you.", .english, ["reply"], false, -3),
      phrase(3, "Olá!", .brazilianPortuguese, ["saudação"], true, -2),
    ],
    history: [
      entry(101, "Hello!", .english, .text, 0),
      entry(102, "Você pode repetir, por favor?", .brazilianPortuguese, .speech, 10),
    ],
    settings: AppSettings(
      isHistoryEnabled: true,
      profile: ProfileBasics(displayName: nil, primaryLanguage: .brazilianPortuguese)
    )
  )
}

@Suite("Fixture schema migration (V2-T10)")
struct FixtureSchemaMigrationTests {
  @Test func versionsStepForwardFromLegacyToCurrent() {
    #expect(FixtureSchemaMigrator.legacyVersion == DataSchemaVersion.initial)
    #expect(FixtureSchemaMigrator.currentVersion == DataSchemaVersion.initial.next)
    #expect(FixtureSchemaMigrator.legacyVersion < FixtureSchemaMigrator.currentVersion)
  }

  @Test func v1FixtureMigratesToExpectedCurrentSnapshot() throws {
    let data = try loadLocalDataFixtureData("store-v1.json")
    let migrated = try FixtureSchemaMigrator.migrateToCurrent(data)
    #expect(migrated == expectedMigratedSnapshot())
    #expect(migrated.schemaVersion == FixtureSchemaMigrator.currentVersion)
    #expect(migrated.settings.profile.primaryLanguage == .brazilianPortuguese)
    #expect(migrated.settings.profile.displayName == nil)
    #expect(migrated.settings.isHistoryEnabled)
  }

  @Test func currentFixtureDecodesUnchangedAndMigrationIsIdempotent() throws {
    let currentData = try loadLocalDataFixtureData("store-current.json")
    let decoded = try LocalDataSnapshot(data: currentData)
    #expect(decoded == expectedMigratedSnapshot())

    let once = try FixtureSchemaMigrator.migrateToCurrent(
      try loadLocalDataFixtureData("store-v1.json"))
    let twice = try FixtureSchemaMigrator.migrateToCurrent(once.encodedData())
    #expect(twice == once)

    let currentUnchanged = try FixtureSchemaMigrator.migrateToCurrent(currentData)
    #expect(currentUnchanged == decoded)
  }

  @Test func migratedSnapshotRestoresIntoFakes() async throws {
    let migrated = try FixtureSchemaMigrator.migrateToCurrent(
      try loadLocalDataFixtureData("store-v1.json"))
    let fakes = LocalDataFakes.make(from: migrated)
    #expect(
      try await fakes.phrases.allPhrases().map(\.text)
        == ["Hello!", "Yes, thank you.", "Olá!"])
    #expect(
      try await fakes.history.allHistoryEntries().map(\.text)
        == ["Você pode repetir, por favor?", "Hello!"])
    #expect(
      try await fakes.settings.profileBasics().primaryLanguage == .brazilianPortuguese)
  }

  @Test func tooNewStoreIsRejectedAndLeftUntouched() throws {
    let data = try loadLocalDataFixtureData("store-too-new.json")
    let original = data
    expectRepositoryError(
      .schemaTooNew(
        stored: DataSchemaVersion(rawValue: 99) ?? .initial,
        supported: FixtureSchemaMigrator.currentVersion)
    ) {
      try FixtureSchemaMigrator.migrateToCurrent(data)
    }
    #expect(data == original)
  }

  @Test func unversionedAndCorruptStoresAreRejectedAndLeftUntouched() throws {
    for name in ["store-unversioned.json", "store-corrupt.json"] {
      let data = try loadLocalDataFixtureData(name)
      expectRepositoryError(.storeCorrupted) {
        try FixtureSchemaMigrator.migrateToCurrent(data)
      }
    }
    expectRepositoryError(.storeCorrupted) {
      try FixtureSchemaMigrator.migrateToCurrent(Data())
    }
    expectRepositoryError(.storeCorrupted) {
      try FixtureSchemaMigrator.migrateToCurrent(Data("not json".utf8))
    }
  }

  @Test func failedMigrationStepLeavesInputUntouchedAndRetriesCleanly() throws {
    // Force-quit / crash mid-migration simulation: the v1 -> v2 step
    // fails, the stored bytes are exactly the v1 bytes afterwards, and a
    // retry from those bytes migrates successfully (atomic cutover).
    let data = try loadLocalDataFixtureData("store-v1.json")
    let original = data

    expectRepositoryError(
      .migrationFailed(
        from: FixtureSchemaMigrator.legacyVersion,
        to: FixtureSchemaMigrator.currentVersion)
    ) {
      try FixtureSchemaMigrator.migrateToCurrent(
        data, simulatingFailureFrom: FixtureSchemaMigrator.legacyVersion)
    }
    #expect(data == original)

    let retried = try FixtureSchemaMigrator.migrateToCurrent(data)
    #expect(retried == expectedMigratedSnapshot())
  }

  @Test func failureSimulationForOtherVersionsDoesNotBlockMigration() throws {
    let data = try loadLocalDataFixtureData("store-v1.json")
    let migrated = try FixtureSchemaMigrator.migrateToCurrent(
      data, simulatingFailureFrom: FixtureSchemaMigrator.currentVersion)
    #expect(migrated == expectedMigratedSnapshot())
  }

  @Test func snapshotEncodingIsDeterministicAndRoundTrips() throws {
    let snapshot = expectedMigratedSnapshot()
    let first = try snapshot.encodedData()
    let second = try snapshot.encodedData()
    #expect(first == second)
    #expect(try LocalDataSnapshot(data: first) == snapshot)
    // Migrating the encoded current snapshot is a no-op.
    #expect(try FixtureSchemaMigrator.migrateToCurrent(first) == snapshot)
  }
}

@Suite("AtomicDataStore force-quit simulation (V2-T10)")
struct AtomicDataStoreTests {
  private func makeStore() throws -> (store: AtomicDataStore, directory: URL) {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent("vocalis-v2-t10-\(UUID().uuidString)", isDirectory: true)
    return (AtomicDataStore(directory: directory), directory)
  }

  private func remove(_ directory: URL) {
    try? FileManager.default.removeItem(at: directory)
  }

  @Test func emptyStoreLoadsNothing() async throws {
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    #expect(try await store.committedData() == nil)
    #expect(await store.hasStagedData() == false)
  }

  @Test func atomicSaveThenLoadRoundTrips() async throws {
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    let snapshot = expectedMigratedSnapshot()
    let data = try snapshot.encodedData()

    try await store.saveAtomically(data)
    #expect(try await store.committedData() == data)
    let loaded = try await store.committedData()
    let loadedData = try #require(loaded)
    #expect(try LocalDataSnapshot(data: loadedData) == snapshot)
    #expect(await store.hasStagedData() == false)
  }

  @Test func crashAfterStagingLeavesCommittedBytesIntact() async throws {
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    let committed = expectedMigratedSnapshot()
    let committedData = try committed.encodedData()
    try await store.saveAtomically(committedData)

    // Simulate a force-quit after staging a newer write, before cutover.
    let newer = LocalDataSnapshot(
      schemaVersion: FixtureSchemaMigrator.currentVersion,
      phrases: [], history: [], settings: LocalDataFixtures.historyDisabledSettings)
    try await store.stage(try newer.encodedData())
    #expect(await store.hasStagedData())

    // Relaunch: only the committed (old) bytes load.
    #expect(try await store.committedData() == committedData)
    let relaunched = try #require(try await store.committedData())
    #expect(try LocalDataSnapshot(data: relaunched) == committed)

    // Launch cleanup discards the staged write; committed data survives.
    try await store.discardStagedData()
    #expect(await store.hasStagedData() == false)
    #expect(try await store.committedData() == committedData)
  }

  @Test func secondAtomicSaveReplacesCompletely() async throws {
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    try await store.saveAtomically(Data("first".utf8))
    try await store.saveAtomically(Data("second".utf8))
    #expect(try await store.committedData() == Data("second".utf8))
  }

  @Test func forceQuitMidMigrationKeepsCommittedV1AndRetries() async throws {
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    let v1Data = try loadLocalDataFixtureData("store-v1.json")
    try await store.saveAtomically(v1Data)

    // The migration step fails after new bytes could have been staged: no
    // cutover happens, exactly the state a force-quit mid-migration leaves.
    expectRepositoryError(
      .migrationFailed(
        from: FixtureSchemaMigrator.legacyVersion,
        to: FixtureSchemaMigrator.currentVersion)
    ) {
      try FixtureSchemaMigrator.migrateToCurrent(
        v1Data, simulatingFailureFrom: FixtureSchemaMigrator.legacyVersion)
    }
    #expect(try await store.committedData() == v1Data)

    // Relaunch: launch cleanup discards the staged write, the committed v1
    // bytes migrate again and the retry commits atomically.
    try await store.stage(try FixtureSchemaMigrator.migrateToCurrent(v1Data).encodedData())
    #expect(await store.hasStagedData())
    try await store.discardStagedData()
    #expect(await store.hasStagedData() == false)

    let committed = try await store.committedData()
    let committedData = try #require(committed)
    #expect(committedData == v1Data)
    let migrated = try FixtureSchemaMigrator.migrateToCurrent(committedData)
    try await store.saveAtomically(try migrated.encodedData())
    let afterRetry = try await store.committedData()
    let afterRetryData = try #require(afterRetry)
    #expect(try LocalDataSnapshot(data: afterRetryData) == expectedMigratedSnapshot())
  }

  @Test func migrationCutoverThroughAtomicStore() async throws {
    // End to end fixture flow: stage v1 bytes, migrate, commit atomically;
    // a crash before the commit leaves v1 bytes to migrate again.
    let (store, directory) = try makeStore()
    defer { remove(directory) }
    let v1Data = try loadLocalDataFixtureData("store-v1.json")
    try await store.saveAtomically(v1Data)

    let migrated = try FixtureSchemaMigrator.migrateToCurrent(v1Data)
    try await store.stage(try migrated.encodedData())
    #expect(try await store.committedData() == v1Data)

    try await store.saveAtomically(try migrated.encodedData())
    let committed = try #require(try await store.committedData())
    #expect(try LocalDataSnapshot(data: committed) == expectedMigratedSnapshot())
    #expect(
      try FixtureSchemaMigrator.migrateToCurrent(committed) == expectedMigratedSnapshot())
  }
}
