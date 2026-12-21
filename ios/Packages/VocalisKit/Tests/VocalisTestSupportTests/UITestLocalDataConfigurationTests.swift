import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func json<T: Encodable>(_ value: T) -> String {
  let encoder = JSONEncoder()
  guard let data = try? encoder.encode(value), let text = String(data: data, encoding: .utf8) else {
    Issue.record("could not encode launch seed")
    return "null"
  }
  return text
}

private func temporaryStoreRoot() -> URL {
  FileManager.default.temporaryDirectory
    .appending(path: "VocalisUITestStores-\(UUID().uuidString)", directoryHint: .isDirectory)
}

private func storedFile(_ root: URL, _ store: String, _ fileName: String) -> URL {
  root.appending(path: store, directoryHint: .isDirectory).appending(path: fileName)
}

@Suite("UI test local-data configuration (V2-T11)")
struct UITestLocalDataConfigurationTests {
  @Test func environmentSeedsDecodeIntoContracts() {
    let settings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: nil, primaryLanguage: .brazilianPortuguese)
    )
    let entry = HistoryEntry(
      id: LocalDataFixtures.historyID(1),
      text: "Olá!",
      language: .brazilianPortuguese,
      source: .speech,
      createdAt: LocalDataFixtures.referenceDate
    )
    let environment = [
      UITestLocalDataConfiguration.phrasesKey: json(LocalDataFixtures.starterPhrases),
      UITestLocalDataConfiguration.historyKey: json([entry]),
      UITestLocalDataConfiguration.settingsKey: json(settings),
    ]
    let configuration = UITestLocalDataConfiguration(
      environment: environment, storeRoot: temporaryStoreRoot())

    #expect(configuration.phraseSeed == LocalDataFixtures.starterPhrases)
    #expect(configuration.historySeed == [entry])
    #expect(configuration.settingsSeed == settings)
    #expect(configuration.storeName == nil)
  }

  @Test func noEnvironmentKeepsFreshInstallDefaults() {
    let configuration = UITestLocalDataConfiguration(
      environment: [:], storeRoot: temporaryStoreRoot())

    #expect(configuration.phraseSeed.isEmpty)
    #expect(configuration.historySeed.isEmpty)
    #expect(configuration.settingsSeed == LocalDataFixtures.defaultSettings)
    #expect(configuration.storeDirectory == nil)
    #expect(!configuration.resetsStore)
  }

  @Test func invalidSeedJSONFallsBackToDefaults() {
    let configuration = UITestLocalDataConfiguration(
      environment: [UITestLocalDataConfiguration.historyKey: "not json"],
      storeRoot: temporaryStoreRoot()
    )

    #expect(configuration.historySeed.isEmpty)
  }

  @Test func storeNameKeepsOnlySafeCharacters() {
    let configuration = UITestLocalDataConfiguration(
      environment: [UITestLocalDataConfiguration.storeKey: "../../evil name/x"],
      storeRoot: temporaryStoreRoot()
    )

    #expect(configuration.storeName == "evilnamex")
  }

  @Test func persistedSliceWinsOnRelaunch() {
    let root = temporaryStoreRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let environment = [UITestLocalDataConfiguration.storeKey: "relaunch"]

    let first = UITestLocalDataConfiguration(environment: environment, storeRoot: root)
    let loaded = first.load([String].self, fileName: "slice.json", seed: ["seed"])
    #expect(loaded == ["seed"])
    first.save(["written"], fileName: "slice.json")

    let second = UITestLocalDataConfiguration(environment: environment, storeRoot: root)
    let reloaded = second.load([String].self, fileName: "slice.json", seed: ["other seed"])
    #expect(reloaded == ["written"])
  }

  @Test func resetDeletesThePersistedSlice() {
    let root = temporaryStoreRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let store = ["UITestLocalDataConfiguration.storeKey": "reset"]
    let first = UITestLocalDataConfiguration(environment: store, storeRoot: root)
    first.save(["old"], fileName: "slice.json")

    var resetting = store
    resetting[UITestLocalDataConfiguration.resetKey] = "1"
    let second = UITestLocalDataConfiguration(environment: resetting, storeRoot: root)
    let loaded = second.load([String].self, fileName: "slice.json", seed: ["fresh"])
    #expect(loaded == ["fresh"])
  }

  @Test func withoutStoreNothingIsWritten() {
    let root = temporaryStoreRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let configuration = UITestLocalDataConfiguration(environment: [:], storeRoot: root)

    let loaded = configuration.load([String].self, fileName: "slice.json", seed: ["seed"])
    #expect(loaded == ["seed"])
    #expect(!FileManager.default.fileExists(atPath: root.path))
  }

  @Test func slicesUseTheUIStoreFileNames() {
    let root = temporaryStoreRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let configuration = UITestLocalDataConfiguration(
      environment: [UITestLocalDataConfiguration.storeKey: "layout"], storeRoot: root)

    configuration.save([1], fileName: UITestLocalDataConfiguration.phrasesFileName)
    configuration.save([2], fileName: UITestLocalDataConfiguration.historyFileName)
    configuration.save([3], fileName: UITestLocalDataConfiguration.settingsFileName)

    for fileName in [
      UITestLocalDataConfiguration.phrasesFileName,
      UITestLocalDataConfiguration.historyFileName,
      UITestLocalDataConfiguration.settingsFileName,
    ] {
      #expect(FileManager.default.fileExists(atPath: storedFile(root, "layout", fileName).path))
    }
  }
}
