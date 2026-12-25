#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hooks that let UI tests seed and persist the
  /// local-data fakes (V2-T11).
  ///
  /// The app's test composition builds the fakes with their default arguments,
  /// so those defaults read this configuration from the launch environment: a
  /// UI test can hand the app starter data and a store name without touching
  /// app-target wiring. With no environment set (every unit test, and normal
  /// launches) the fakes behave exactly as before: in-memory, empty, defaults.
  ///
  /// Keys:
  /// - `VOCALIS_UITEST_STORE`: store name. When set, each fake loads its slice
  ///   from `<Application Support>/VocalisUITestStores/<name>/` on launch and
  ///   saves after every successful mutation, so data survives an app relaunch.
  ///   Only ASCII letters, digits, `-` and `_` are kept.
  /// - `VOCALIS_UITEST_RESET_STORE`: `1` deletes each fake's persisted slice
  ///   before loading, for a fresh first launch of a test.
  /// - `VOCALIS_UITEST_PHRASES`, `VOCALIS_UITEST_HISTORY`,
  ///   `VOCALIS_UITEST_SETTINGS`: JSON seeds, used when no persisted slice
  ///   exists (or after a reset).
  public struct UITestLocalDataConfiguration: Sendable {
    /// JSON seed of the phrase bank (`[PhraseItem]`).
    public static let phrasesKey = "VOCALIS_UITEST_PHRASES"

    /// JSON seed of history entries (`[HistoryEntry]`).
    public static let historyKey = "VOCALIS_UITEST_HISTORY"

    /// JSON seed of settings (`AppSettings`).
    public static let settingsKey = "VOCALIS_UITEST_SETTINGS"

    /// Name of the persisted UI-test store.
    public static let storeKey = "VOCALIS_UITEST_STORE"

    /// `1` resets the persisted UI-test store before loading.
    public static let resetKey = "VOCALIS_UITEST_RESET_STORE"

    /// File name of the persisted phrase slice.
    public static let phrasesFileName = "phrases.json"

    /// File name of the persisted history slice.
    public static let historyFileName = "history.json"

    /// File name of the persisted settings slice.
    public static let settingsFileName = "settings.json"

    private let environment: [String: String]
    private let storeRoot: URL

    /// Creates a configuration.
    ///
    /// - Parameters:
    ///   - environment: Launch environment to read. Defaults to the process
    ///     environment; tests pass explicit dictionaries.
    ///   - storeRoot: Directory holding one subdirectory per store name.
    ///     Defaults to `VocalisUITestStores` under Application Support.
    public init(
      environment: [String: String] = ProcessInfo.processInfo.environment,
      storeRoot: URL? = nil
    ) {
      self.environment = environment
      self.storeRoot = storeRoot ?? Self.defaultStoreRoot
    }

    /// Configuration of the running process.
    public static var current: UITestLocalDataConfiguration {
      UITestLocalDataConfiguration()
    }

    private static var defaultStoreRoot: URL {
      let support =
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ?? FileManager.default.temporaryDirectory
      return support.appending(path: "VocalisUITestStores", directoryHint: .isDirectory)
    }

    /// Sanitized store name, or `nil` when no store was requested.
    public var storeName: String? {
      guard let raw = environment[Self.storeKey] else {
        return nil
      }
      let sanitized = raw.filter {
        $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_")
      }
      return sanitized.isEmpty ? nil : String(sanitized)
    }

    /// Directory of the requested store, or `nil` when no store was requested.
    public var storeDirectory: URL? {
      guard let storeName else {
        return nil
      }
      return storeRoot.appending(path: storeName, directoryHint: .isDirectory)
    }

    /// Whether this launch starts the store from scratch.
    public var resetsStore: Bool {
      environment[Self.resetKey] == "1"
    }

    /// Seeded phrase bank, or `[]`.
    public var phraseSeed: [PhraseItem] {
      seed([PhraseItem].self, key: Self.phrasesKey) ?? []
    }

    /// Seeded history entries, or `[]`.
    public var historySeed: [HistoryEntry] {
      seed([HistoryEntry].self, key: Self.historyKey) ?? []
    }

    /// Seeded settings, or the fresh-install defaults.
    public var settingsSeed: AppSettings {
      seed(AppSettings.self, key: Self.settingsKey) ?? LocalDataFixtures.defaultSettings
    }

    /// Loads the persisted slice named `fileName`, falling back to `seed`.
    ///
    /// A reset launch deletes that slice first. When no persisted slice exists
    /// the seed is written, so the first relaunch sees exactly what the first
    /// launch held. Without a store name this returns `seed` and writes nothing.
    public func load<T: Codable>(_ type: T.Type, fileName: String, seed: T) -> T {
      guard let storeDirectory else {
        return seed
      }
      let url = storeDirectory.appending(path: fileName)
      if resetsStore {
        try? FileManager.default.removeItem(at: url)
      }
      if let data = try? Data(contentsOf: url),
        let stored = try? JSONDecoder().decode(T.self, from: data)
      {
        return stored
      }
      save(seed, fileName: fileName)
      return seed
    }

    /// Saves one slice atomically. Failures are ignored: test-support state must
    /// never change app behavior, and the next write retries.
    public func save<T: Encodable>(_ value: T, fileName: String) {
      guard let storeDirectory else {
        return
      }
      do {
        try FileManager.default.createDirectory(
          at: storeDirectory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(value)
        try data.write(to: storeDirectory.appending(path: fileName), options: .atomic)
      } catch {
        return
      }
    }

    private func seed<T: Decodable>(_ type: T.Type, key: String) -> T? {
      guard let raw = environment[key], let data = raw.data(using: .utf8) else {
        return nil
      }
      return try? JSONDecoder().decode(T.self, from: data)
    }
  }
#endif
