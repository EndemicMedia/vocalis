import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// Failure the injected save hook throws in atomicity tests.
struct InjectedStoreFailure: Error {}

/// Deterministic clock, save counter and save-failure switch for one
/// repository under test.
///
/// `@unchecked Sendable` because every stored property is either immutable
/// or guarded by `lock`; the repository's `@Sendable` save hook captures it.
final class TestStoreProbe: @unchecked Sendable {
  private let lock = NSLock()
  private var date: Date
  private var saves = 0
  private var failsSaves = false

  /// Creates a probe whose clock starts at `start`.
  init(start: Date = LocalDataFixtures.referenceDate) {
    self.date = start
  }

  /// Clock closure: returns the next second on every call.
  var now: @Sendable () -> Date {
    {
      self.lock.lock()
      defer { self.lock.unlock() }
      let current = self.date
      self.date = current.addingTimeInterval(1)
      return current
    }
  }

  /// Save hook: throws while ``failSaves(_:)`` set failure, otherwise counts
  /// the save that is about to happen.
  var beforeSave: @Sendable () throws -> Void {
    {
      self.lock.lock()
      defer { self.lock.unlock() }
      if self.failsSaves {
        throw InjectedStoreFailure()
      }
      self.saves += 1
    }
  }

  /// Number of saves attempted successfully so far.
  var saveCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return saves
  }

  /// Makes the next and following saves throw until set back to `false`.
  func failSaves(_ shouldFail: Bool) {
    lock.lock()
    defer { lock.unlock() }
    failsSaves = shouldFail
  }
}

/// Repository over `container` driven by `probe`.
func makeRepository(
  container: ModelContainer,
  retentionLimit: Int = HistoryEntry.defaultRetentionLimit,
  primaryLanguage: LanguageTag = .english,
  probe: TestStoreProbe = TestStoreProbe()
) -> SwiftDataRepository {
  SwiftDataRepository(
    container: container,
    primaryLanguage: primaryLanguage,
    retentionLimit: retentionLimit,
    now: probe.now,
    beforeSave: probe.beforeSave
  )
}

/// Asserts `operation` throws exactly `expected`.
func expectError<T>(
  _ expected: RepositoryError,
  _ operation: () async throws -> T,
  sourceLocation: SourceLocation = #_sourceLocation
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded", sourceLocation: sourceLocation)
  } catch let error as RepositoryError {
    #expect(error == expected, sourceLocation: sourceLocation)
  } catch {
    Issue.record("expected \(expected), got \(error)", sourceLocation: sourceLocation)
  }
}

// MARK: - Store inspection

/// Phrase rows as contract snapshots, in list order.
func storedPhraseItems(in container: ModelContainer) throws -> [PhraseItem] {
  let context = ModelContext(container)
  let records = try context.fetch(FetchDescriptor<VocalisSchemaV2.PhraseRecord>())
  return records.compactMap(\.phraseItem).sorted(by: PhraseItem.precedesInList)
}

/// Number of phrase rows, including damaged ones.
func storedPhraseCount(in container: ModelContainer) throws -> Int {
  try ModelContext(container).fetchCount(FetchDescriptor<VocalisSchemaV2.PhraseRecord>())
}

/// History rows as contract snapshots, newest first.
func storedHistoryEntries(in container: ModelContainer) throws -> [HistoryEntry] {
  let context = ModelContext(container)
  let records = try context.fetch(FetchDescriptor<VocalisSchemaV3.HistoryRecord>())
  return records.compactMap(\.historyEntry).sorted(by: HistoryEntry.precedesInList)
}

/// Every stored history text, newest first. The disabled-mode no-text check
/// inspects this.
func storedHistoryTexts(in container: ModelContainer) throws -> [String] {
  try storedHistoryEntries(in: container).map(\.text)
}

/// Number of history rows, including damaged ones.
func storedHistoryCount(in container: ModelContainer) throws -> Int {
  try ModelContext(container).fetchCount(FetchDescriptor<VocalisSchemaV3.HistoryRecord>())
}

/// The settings row as a contract snapshot, or `nil` when no row is stored.
func storedSettings(in container: ModelContainer) throws -> AppSettings? {
  let context = ModelContext(container)
  let records = try context.fetch(FetchDescriptor<VocalisSchemaV2.SettingsRecord>())
  return records.first?.appSettings
}

// MARK: - File stores

/// Creates an empty temporary directory for one file-store test. The caller
/// removes it with ``removeStoreDirectory(_:)``.
func makeStoreDirectory() throws -> URL {
  let directory = FileManager.default.temporaryDirectory
    .appending(path: "vocalis-test-\(UUID().uuidString)", directoryHint: .isDirectory)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
  return directory
}

/// Removes a directory made by ``makeStoreDirectory()`` and everything in it.
func removeStoreDirectory(_ directory: URL) {
  try? FileManager.default.removeItem(at: directory)
}

/// Store file URL inside a directory made by ``makeStoreDirectory()``.
func storeURL(in directory: URL) -> URL {
  directory.appending(path: "Vocalis.store", directoryHint: .notDirectory)
}

/// Every byte of every regular file under `directory`, including the store's
/// `-wal` and `-shm` sidecars. The disabled-mode no-text test inspects this.
func storeDirectoryBytes(at directory: URL) throws -> Data {
  guard
    let enumerator = FileManager.default.enumerator(
      at: directory,
      includingPropertiesForKeys: [.isRegularFileKey]
    )
  else {
    return Data()
  }
  var bytes = Data()
  for case let fileURL as URL in enumerator {
    let isRegularFile = try fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile
    guard isRegularFile == true else {
      continue
    }
    bytes.append(try Data(contentsOf: fileURL))
  }
  return bytes
}

/// Whether `text` occurs as UTF-8 bytes in `data`.
func containsUTF8(_ text: String, in data: Data) -> Bool {
  data.range(of: Data(text.utf8)) != nil
}
