import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("LocalData seed fixtures (V2-T10)")
struct LocalDataSeedFixtureTests {
  @Test func seedSpecsCoverBothLanguages() throws {
    let specs = LocalDataFixtures.seedPhraseSpecs
    #expect(specs.count == 24)
    #expect(LocalDataFixtures.seedSpecCountPerLanguage == [.english: 12, .brazilianPortuguese: 12])
    #expect(specs.filter(\.isFavorite).count == 4)
    #expect(
      specs.filter(\.isFavorite).map(\.language)
        == [.english, .brazilianPortuguese, .english, .brazilianPortuguese])
    // Texts unique per language-key, so the seeder installs each once.
    let keys = Set(specs.map { "\($0.language.rawValue)|\($0.text)" })
    #expect(keys.count == specs.count)
    for spec in specs {
      try spec.content.validate()
    }
  }

  @Test func seedSpecsMatchExpectedSeedCountsFixture() throws {
    // TestFixtures/seed/expected-seed-counts.json is the shared A4 counts
    // fixture; the production catalog test in VocalisPersistenceTests reads
    // the same file, so both sides stay tied to one set of numbers.
    let counts = try loadSeedCountFixtureJSON()
    let specs = LocalDataFixtures.seedPhraseSpecs
    #expect(counts.catalogVersion == 1)
    #expect(specs.count == counts.total)
    let expectedCounts = Dictionary(
      uniqueKeysWithValues: counts.byLanguage.compactMap { raw, count in
        LanguageTag(rawValue: raw).map { ($0, count) }
      })
    #expect(LocalDataFixtures.seedSpecCountPerLanguage == expectedCounts)
    #expect(specs.filter(\.isFavorite).count == counts.favorites)
    for language in LanguageTag.mvpLanguages {
      let favorites = specs.filter { $0.isFavorite && $0.language == language }.count
      #expect(favorites == counts.favoritesByLanguage[language.rawValue])
    }
  }

  @Test func seedJSONFixtureMirrorsSwiftSpecs() throws {
    let fixture = try loadSeedFixtureJSON()
    #expect(fixture.version == 1)
    let specs = LocalDataFixtures.seedPhraseSpecs
    #expect(fixture.phrases.count == specs.count)
    for (jsonPhrase, spec) in zip(fixture.phrases, specs) {
      #expect(jsonPhrase.text == spec.text)
      #expect(jsonPhrase.language == spec.language.rawValue)
      #expect(jsonPhrase.tags == spec.tags)
      #expect(jsonPhrase.isFavorite == spec.isFavorite)
    }
  }

  @Test func historyFixturesAreDeterministicAndOrdered() {
    let entries = LocalDataFixtures.historyEntries
    #expect(entries.count == 4)
    #expect(entries.map(\.id) == (101...104).map { LocalDataFixtures.fixtureID(UInt64($0)) })
    #expect(entries.map(\.createdAt) == entries.map(\.createdAt).sorted())
    #expect(
      entries.sorted(by: HistoryEntry.precedesInList).map(\.text) == [
        "Thank you.", "Água, por favor.", "Você pode repetir, por favor?", "Hello!",
      ])
    #expect(LocalDataFixtures.historyEntries == entries)
  }

  @Test func settingsVariantsAreDistinctAndValid() throws {
    #expect(LocalDataFixtures.historyDisabledSettings.isHistoryEnabled == false)
    #expect(LocalDataFixtures.portugueseSettings.profile.primaryLanguage == .brazilianPortuguese)
    #expect(LocalDataFixtures.portugueseSettings.profile.displayName == "Ana")
    #expect(LocalDataFixtures.disabledPortugueseSettings.isHistoryEnabled == false)
    #expect(LocalDataFixtures.namedProfile.displayName == "Ana")
    try LocalDataFixtures.namedProfile.validate()
    #expect(
      Set([
        LocalDataFixtures.defaultSettings, LocalDataFixtures.historyDisabledSettings,
        LocalDataFixtures.portugueseSettings, LocalDataFixtures.disabledPortugueseSettings,
      ]).count
        == 4)
  }

  @Test func generatedFixtureContentsAreDeterministic() {
    let contents = LocalDataFixtures.fixturePhraseContents(count: 3)
    #expect(contents.map(\.text) == ["Fixture phrase 1", "Fixture phrase 2", "Fixture phrase 3"])
    #expect(LocalDataFixtures.fixturePhraseContents(count: 0).isEmpty)
    #expect(LocalDataFixtures.fixturePhraseContents(count: -1).isEmpty)
    #expect(
      LocalDataFixtures.fixtureHistoryEntry(index: 7).id == LocalDataFixtures.fixtureID(207))
    #expect(LocalDataFixtures.textAtLimit.count == ContentLimits.maximumTextLength)
    #expect(LocalDataFixtures.textOverLimit.count == ContentLimits.maximumTextLength + 1)
  }
}

@Suite("LocalData seeding and round-trip (V2-T10)")
struct LocalDataSeedingRoundTripTests {
  @Test func seedingInstallsSeededPhrasesWithFavoritesAndOrder() async throws {
    let fakes = LocalDataFakes.make()
    let added = try await LocalDataSeeder.seedStarterPhrases(into: fakes.phrases)

    #expect(added.count == 24)
    #expect(added.allSatisfy { $0.source == .seeded })
    #expect(added.map(\.text) == LocalDataFixtures.seedPhraseSpecs.map(\.text))
    #expect(added.map(\.isFavorite) == LocalDataFixtures.seedPhraseSpecs.map(\.isFavorite))
    #expect(added.map(\.id) == (1...24).map { LocalDataFixtures.phraseID(UInt64($0)) })
    let favorites = try await fakes.phrases.favoritePhrases()
    #expect(favorites.count == 4)
  }

  @Test func reseedingIsIdempotentAndPreservesUserEdits() async throws {
    let fakes = LocalDataFakes.make()
    _ = try await LocalDataSeeder.seedStarterPhrases(into: fakes.phrases)
    let firstPass = try await fakes.phrases.allPhrases()

    // User edits a seeded phrase (same text identity for the seeder key is
    // the text; here the edit changes tags only and keeps the text).
    let target = firstPass[0]
    let edited = try await fakes.phrases.updatePhrase(
      id: target.id,
      with: PhraseContent(text: target.text, language: target.language, tags: ["mine"]))
    #expect(edited.tags == ["mine"])

    let secondPass = try await LocalDataSeeder.seedStarterPhrases(into: fakes.phrases)
    #expect(secondPass.isEmpty)
    let stored = try await fakes.phrases.allPhrases()
    #expect(stored.count == firstPass.count)
    #expect(stored.first(where: { $0.id == target.id }) == edited)
  }

  @Test func seedingSkipsTextsAlreadyPresentFromAnySource() async throws {
    let fakes = LocalDataFakes.make()
    let firstSeed = try #require(LocalDataFixtures.seedPhraseSpecs.first)
    _ = try await fakes.phrases.addPhrase(firstSeed.content)

    let added = try await LocalDataSeeder.seedStarterPhrases(into: fakes.phrases)
    #expect(added.count == 23)
    #expect(!added.contains { $0.text == firstSeed.text })
    let authored = try await fakes.phrases.searchPhrases(firstSeed.text)
    #expect(authored.count == 1)
    #expect(authored.first?.source == .authored)
  }

  @Test func historySeedingIsIdempotent() async throws {
    let fakes = LocalDataFakes.make()
    let recorded = try await LocalDataSeeder.seedHistory(
      LocalDataFixtures.historyDrafts, into: fakes.history)
    #expect(recorded.count == 3)

    let again = try await LocalDataSeeder.seedHistory(
      LocalDataFixtures.historyDrafts, into: fakes.history)
    #expect(again.isEmpty)
    #expect(try await fakes.history.allHistoryEntries().count == 3)
  }

  @Test func historySeedingIntoDisabledHistoryInstallsNothing() async throws {
    let fakes = LocalDataFakes.make(settings: LocalDataFixtures.historyDisabledSettings)
    let recorded = try await LocalDataSeeder.seedHistory(
      LocalDataFixtures.historyDrafts, into: fakes.history)
    #expect(recorded.isEmpty)
    #expect(await fakes.history.storedTexts().isEmpty)
    #expect(await fakes.history.disabledAppendCount == 3)
  }

  @Test func snapshotRoundTripRestoresEqualStore() async throws {
    let fakes = LocalDataFakes.make()
    _ = try await LocalDataSeeder.seedStarterPhrases(into: fakes.phrases)
    _ = try await LocalDataSeeder.seedHistory(
      LocalDataFixtures.historyDrafts, into: fakes.history)
    _ = try await fakes.settings.setProfileBasics(LocalDataFixtures.namedProfile)
    _ = try await fakes.settings.setHistoryEnabled(false)

    let snapshot = try await LocalDataSnapshot.capture(
      phrases: fakes.phrases, history: fakes.history, settings: fakes.settings)
    #expect(snapshot.schemaVersion == FixtureSchemaMigrator.currentVersion)

    let data = try snapshot.encodedData()
    #expect(try data == snapshot.encodedData())
    let decoded = try LocalDataSnapshot(data: data)
    #expect(decoded == snapshot)

    let restored = LocalDataFakes.make(from: decoded)
    let restoredPhrases = try await restored.phrases.allPhrases()
    let originalPhrases = try await fakes.phrases.allPhrases()
    #expect(restoredPhrases == originalPhrases)
    let restoredHistory = try await restored.history.allHistoryEntries()
    let originalHistory = try await fakes.history.allHistoryEntries()
    #expect(restoredHistory == originalHistory)
    #expect(try await restored.settings.settings() == snapshot.settings)
    #expect(!snapshot.settings.isHistoryEnabled)
  }

  @Test func undoTokensDoNotSurviveSnapshotRelaunch() async throws {
    let fakes = LocalDataFakes.make(phrases: LocalDataFixtures.starterPhrases)
    let target = LocalDataFixtures.starterPhrases[0]
    let deletion = try await fakes.phrases.deletePhrase(id: target.id)

    let snapshot = try await LocalDataSnapshot.capture(
      phrases: fakes.phrases, history: fakes.history, settings: fakes.settings)
    let relaunched = LocalDataFakes.make(from: snapshot)

    do {
      _ = try await relaunched.phrases.undoPhraseDeletion(deletion)
      Issue.record("expected undoUnavailable after relaunch, but undo succeeded")
    } catch let error as RepositoryError {
      #expect(error == .undoUnavailable)
    }
    #expect(try await relaunched.phrases.allPhrases().count == 3)
  }

  @Test func snapshotCaptureUsesProtocolExistentialsOnly() async throws {
    // Capture through `any` values: the helper must not need the fakes.
    let fakes = LocalDataFakes.make(phrases: LocalDataFixtures.starterPhrases)
    let phrases: any PhraseRepository = fakes.phrases
    let history: any HistoryRepository = fakes.history
    let settings: any SettingsRepository = fakes.settings
    let snapshot = try await LocalDataSnapshot.capture(
      phrases: phrases, history: history, settings: settings)
    #expect(snapshot.phrases == LocalDataFixtures.starterPhrases)
    #expect(snapshot.settings == LocalDataFixtures.defaultSettings)
  }
}

private struct SeedFixtureJSON: Decodable {
  let version: Int
  let phrases: [Phrase]

  struct Phrase: Decodable {
    let text: String
    let language: String
    let tags: [String]
    let isFavorite: Bool
  }
}

private func loadSeedFixtureJSON() throws -> SeedFixtureJSON {
  let data = try loadLocalDataFixtureData("seed-phrases.json")
  return try JSONDecoder().decode(SeedFixtureJSON.self, from: data)
}

/// Counts fixture shared with the production catalog test (V2-T05).
private struct SeedCountFixtureJSON: Decodable {
  let catalogVersion: Int
  let total: Int
  let byLanguage: [String: Int]
  let favorites: Int
  let favoritesByLanguage: [String: Int]
}

private func loadSeedCountFixtureJSON() throws -> SeedCountFixtureJSON {
  let data = try loadRepositoryFixtureData("TestFixtures/seed/expected-seed-counts.json")
  return try JSONDecoder().decode(SeedCountFixtureJSON.self, from: data)
}

/// Finds a file under the repo-root `TestFixtures/local-data/` directory by
/// walking up from this test file, as the shell fixture loader does.
func loadLocalDataFixtureData(_ name: String) throws -> Data {
  try loadRepositoryFixtureData("TestFixtures/local-data/\(name)")
}

/// Finds a repo-root-relative fixture by walking up from this test file.
func loadRepositoryFixtureData(_ relativePath: String) throws -> Data {
  var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
  for _ in 0..<12 {
    let candidate = directory.appendingPathComponent(relativePath)
    if FileManager.default.fileExists(atPath: candidate.path) {
      return try Data(contentsOf: candidate)
    }
    directory.deleteLastPathComponent()
  }
  Issue.record("\(relativePath) not found above #filePath")
  return Data()
}
