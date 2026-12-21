import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// In-memory ``SeedStateStore`` with scriptable load and save errors.
///
/// `@unchecked Sendable` because every stored property is guarded by `lock`.
private final class InMemorySeedStateStore: SeedStateStore, @unchecked Sendable {
  private let lock = NSLock()
  private var state: SeedState?
  private var loadError: RepositoryError?
  private var saveError: RepositoryError?
  private var saves = 0

  init(
    state: SeedState? = nil,
    loadError: RepositoryError? = nil,
    saveError: RepositoryError? = nil
  ) {
    self.state = state
    self.loadError = loadError
    self.saveError = saveError
  }

  var storedState: SeedState? {
    lock.lock()
    defer { lock.unlock() }
    return state
  }

  var saveCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return saves
  }

  func setSaveError(_ error: RepositoryError?) {
    lock.lock()
    defer { lock.unlock() }
    saveError = error
  }

  func forgetState() {
    lock.lock()
    defer { lock.unlock() }
    state = nil
  }

  func load() throws(RepositoryError) -> SeedState? {
    lock.lock()
    defer { lock.unlock() }
    if let loadError {
      throw loadError
    }
    return state
  }

  func save(_ state: SeedState) throws(RepositoryError) {
    lock.lock()
    defer { lock.unlock() }
    if let saveError {
      throw saveError
    }
    self.state = state
    saves += 1
  }
}

/// Small catalog entry for tests that need a custom version sequence.
private func makeSeed(
  _ number: Int,
  _ text: String,
  _ language: LanguageTag,
  isFavorite: Bool = false
) -> SeedPhrase {
  SeedPhrase(
    id: SeedPhraseID.make(number),
    text: text,
    language: language,
    tags: ["starter"],
    isFavorite: isFavorite
  )
}

@Suite("SeedInstaller")
struct SeedInstallerTests {
  @Test func catalogServesBothLanguagesWithExpectedCounts() {
    let catalog = SeedCatalog.current

    #expect(catalog.phrases.count == 24)
    #expect(catalog.phrases(for: .english).count == 12)
    #expect(catalog.phrases(for: .brazilianPortuguese).count == 12)
    #expect(catalog.favorites.count == 4)
    #expect(catalog.favorites.filter { $0.language == .english }.count == 2)
    #expect(catalog.favorites.filter { $0.language == .brazilianPortuguese }.count == 2)
    #expect(Set(catalog.phrases.map(\.language)) == Set(LanguageTag.mvpLanguages))
  }

  @Test func catalogMatchesTheA4SeedCountFixture() throws {
    // TestFixtures/seed/expected-seed-counts.json is the A4 fixture (A0
    // added it here under an ownership exception until A4 takes it in V2-T10).
    let url = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()  // VocalisPersistenceTests
      .deletingLastPathComponent()  // Tests
      .deletingLastPathComponent()  // VocalisKit
      .deletingLastPathComponent()  // Packages
      .deletingLastPathComponent()  // ios
      .deletingLastPathComponent()  // repo root
      .appendingPathComponent("TestFixtures/seed/expected-seed-counts.json")
    struct Fixture: Decodable {
      let catalogVersion: Int
      let total: Int
      let byLanguage: [String: Int]
      let favorites: Int
      let favoritesByLanguage: [String: Int]
    }
    let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    let catalog = SeedCatalog.current

    #expect(catalog.version == fixture.catalogVersion)
    #expect(catalog.phrases.count == fixture.total)
    for language in LanguageTag.mvpLanguages {
      #expect(catalog.phrases(for: language).count == fixture.byLanguage[language.rawValue])
      #expect(
        catalog.favorites.filter { $0.language == language }.count
          == fixture.favoritesByLanguage[language.rawValue]
      )
    }
    #expect(catalog.favorites.count == fixture.favorites)
  }

  @Test func newerRecordedVersionDoesNotAddOldSeeds() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let store = InMemorySeedStateStore(
      state: SeedState(version: SeedCatalog.current.version + 1, installedIDs: [])
    )
    let installer = SeedInstaller(catalog: SeedCatalog.current, stateStore: store)

    let result = try installer.installIfNeeded(into: container)

    #expect(result.insertedIDs.isEmpty)
    #expect(result.state.version == SeedCatalog.current.version + 1)
  }

  @Test func catalogIDsAreUniqueAndContentIsValid() throws {
    let catalog = SeedCatalog.current

    #expect(catalog.ids.count == catalog.phrases.count)
    for seed in catalog.phrases {
      #expect(LanguageTag(rawValue: seed.language.rawValue) == seed.language)
      try seed.content.validate()
    }
  }

  @Test func catalogRoundTripsThroughJSON() throws {
    let catalog = SeedCatalog.current
    let data = try JSONEncoder().encode(catalog)
    let decoded = try JSONDecoder().decode(SeedCatalog.self, from: data)

    #expect(decoded == catalog)
  }

  @Test func freshStoreInstallsTheWholeBankOnce() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore()
    let installer = SeedInstaller(stateStore: stateStore)

    let first = try installer.installIfNeeded(into: container)
    let stored = try storedPhraseItems(in: container)

    #expect(first.insertedCount == SeedCatalog.current.phrases.count)
    #expect(stored.count == SeedCatalog.current.phrases.count)
    #expect(stored.map(\.id) == SeedCatalog.current.phrases.map(\.id))
    #expect(stored.allSatisfy { $0.source == .seeded })
    #expect(stored.filter { $0.language == .english }.count == 12)
    #expect(stored.filter { $0.language == .brazilianPortuguese }.count == 12)
    #expect(stored.filter(\.isFavorite).count == 4)
    #expect(
      stateStore.storedState
        == SeedState(version: SeedCatalog.current.version, installedIDs: SeedCatalog.current.ids)
    )

    let second = try installer.installIfNeeded(into: container)
    #expect(second.insertedCount == 0)
    #expect(try storedPhraseCount(in: container) == SeedCatalog.current.phrases.count)
  }

  @Test func everySeedKeepsItsLanguageTagInTheStore() throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    try SeedInstaller(stateStore: InMemorySeedStateStore()).installIfNeeded(into: container)
    let stored = try storedPhraseItems(in: container)

    for seed in SeedCatalog.current.phrases {
      let item = stored.first { $0.id == seed.id }
      #expect(item?.language == seed.language)
    }
  }

  @Test func editedSeedKeepsUserContentAndFavoriteFlag() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore()
    let installer = SeedInstaller(stateStore: stateStore)
    try installer.installIfNeeded(into: container)
    let repository = makeRepository(container: container)
    let seeded = try await repository.allPhrases()
    let target = try #require(seeded.first { $0.isFavorite })

    try await repository.updatePhrase(
      id: target.id,
      with: PhraseContent(text: "My own words", language: .english, tags: ["mine"])
    )
    try await repository.setFavorite(false, forPhraseID: target.id)
    try installer.installIfNeeded(into: container)

    let stored = try storedPhraseItems(in: container)
    let edited = stored.first { $0.id == target.id }
    #expect(stored.count == SeedCatalog.current.phrases.count)
    #expect(edited?.text == "My own words")
    #expect(edited?.tags == ["mine"])
    #expect(edited?.isFavorite == false)
  }

  @Test func deletedSeedIsNotReadded() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let installer = SeedInstaller(stateStore: InMemorySeedStateStore())
    try installer.installIfNeeded(into: container)
    let repository = makeRepository(container: container)
    let first = try #require(try await repository.allPhrases().first)

    try await repository.deletePhrase(id: first.id)
    try installer.installIfNeeded(into: container)

    let stored = try storedPhraseItems(in: container)
    #expect(stored.count == SeedCatalog.current.phrases.count - 1)
    #expect(!stored.contains { $0.id == first.id })
  }

  @Test func lostStateDoesNotReaddDeletedSeeds() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore()
    let installer = SeedInstaller(stateStore: stateStore)
    try installer.installIfNeeded(into: container)
    let repository = makeRepository(container: container)
    let first = try #require(try await repository.allPhrases().first)

    try await repository.deletePhrase(id: first.id)
    stateStore.forgetState()
    try installer.installIfNeeded(into: container)

    let stored = try storedPhraseItems(in: container)
    #expect(stored.count == SeedCatalog.current.phrases.count - 1)
    #expect(!stored.contains { $0.id == first.id })
    #expect(stateStore.storedState?.installedIDs == SeedCatalog.current.ids)
  }

  @Test func newCatalogVersionAddsOnlyNewSeeds() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore()
    let first = makeSeed(1, "Hello", .english)
    let second = makeSeed(2, "Olá", .brazilianPortuguese)
    let third = makeSeed(3, "Help", .english)
    let v1 = SeedCatalog(version: 1, phrases: [first, second])
    let v2 = SeedCatalog(version: 2, phrases: [first, second, third])

    try SeedInstaller(catalog: v1, stateStore: stateStore).installIfNeeded(into: container)
    let repository = makeRepository(container: container)
    try await repository.updatePhrase(
      id: first.id,
      with: PhraseContent(text: "Hello there", language: .english)
    )
    let result = try SeedInstaller(catalog: v2, stateStore: stateStore)
      .installIfNeeded(into: container)

    #expect(result.insertedIDs == [third.id])
    #expect(try storedPhraseCount(in: container) == 3)
    let stored = try storedPhraseItems(in: container)
    #expect(stored.first { $0.id == first.id }?.text == "Hello there")
    #expect(stateStore.storedState?.version == 2)
  }

  @Test func corruptStateFailsClosedWithoutWriting() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore(loadError: .storeCorrupted)

    await expectError(.storeCorrupted) {
      try SeedInstaller(stateStore: stateStore).installIfNeeded(into: container)
    }
    #expect(try storedPhraseCount(in: container) == 0)
  }

  @Test func stateSaveFailureKeepsSeedsAndTheNextRunRecovers() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let stateStore = InMemorySeedStateStore(saveError: .storageFailure)
    let installer = SeedInstaller(stateStore: stateStore)

    await expectError(.storageFailure) {
      try installer.installIfNeeded(into: container)
    }
    #expect(try storedPhraseCount(in: container) == SeedCatalog.current.phrases.count)

    stateStore.setSaveError(nil)
    let recovered = try installer.installIfNeeded(into: container)
    #expect(recovered.insertedCount == 0)
    #expect(try storedPhraseCount(in: container) == SeedCatalog.current.phrases.count)
    #expect(stateStore.storedState?.installedIDs == SeedCatalog.current.ids)
  }

  @Test func fileStoreSeedsOnceAcrossRelaunches() throws {
    let directory = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer {
      try? FileManager.default.removeItem(at: directory)
    }
    let storeURL = directory.appending(path: "Vocalis.store")
    let installer = SeedInstaller(
      stateStore: SeedStateFile(url: directory.appending(path: "SeedState.json"))
    )

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let first = try installer.installIfNeeded(into: firstContainer)
    #expect(first.insertedCount == SeedCatalog.current.phrases.count)

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    let second = try installer.installIfNeeded(into: secondContainer)
    #expect(second.insertedCount == 0)
    #expect(try storedPhraseCount(in: secondContainer) == SeedCatalog.current.phrases.count)
  }

  @Test func seedStateFileRoundTripsAndRejectsGarbage() async throws {
    let directory = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer {
      try? FileManager.default.removeItem(at: directory)
    }
    let file = SeedStateFile(url: directory.appending(path: "SeedState.json"))
    #expect(try file.load() == nil)

    let state = SeedState(
      version: 3,
      installedIDs: [SeedPhraseID.make(1), SeedPhraseID.make(2)]
    )
    try file.save(state)
    #expect(try file.load() == state)

    try Data("not json".utf8).write(to: file.url)
    await expectError(.storeCorrupted) {
      try file.load()
    }
  }
}
