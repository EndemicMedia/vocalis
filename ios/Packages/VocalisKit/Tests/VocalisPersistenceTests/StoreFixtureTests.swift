import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// The committed v1 and v2 stores of `TestFixtures/local-data/` (D27, P2-6).
///
/// They are written once, by the shipped schemas:
/// `VOCALIS_WRITE_STORE_FIXTURES=1 swift test --filter StoreFixtureTests`.
@Suite("Stored schema fixtures", .serialized)
struct StoreFixtureTests {
  private static let writes =
    ProcessInfo.processInfo.environment["VOCALIS_WRITE_STORE_FIXTURES"] == "1"

  private static func fixtureURL(_ name: String) -> URL {
    // This file is six path components below the repository root.
    let root = (0..<6).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent()
    }
    return root.appending(path: "TestFixtures/local-data/\(name).store")
  }

  @Test(.enabled(if: writes)) func writeFixtures() throws {
    try write(VocalisSchemaV1.self, to: "v1") { context in
      context.insert(
        VocalisSchemaV1.HistoryRecord(entry: Self.entry))
      context.insert(VocalisSchemaV1.SchemaVersionRecord(version: .initial))
    }
    try write(VocalisSchemaV2.self, to: "v2") { context in
      context.insert(VocalisSchemaV2.HistoryRecord(entry: Self.entry))
      context.insert(VocalisSchemaV2.SchemaVersionRecord(version: .initial.next))
    }
  }

  @Test(arguments: ["v1", "v2"]) func fixtureOpensAndKeepsItsHistory(name: String) async throws {
    // A copy, because opening migrates the files in place.
    let directory = FileManager.default.temporaryDirectory.appending(
      path: "vocalis-fixture-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let copy = LocalDataFiles.storeURL(in: directory)
    let fixture = Self.fixtureURL(name)
    try FileManager.default.copyItem(at: fixture, to: copy)
    // Rows not yet checkpointed live in the write-ahead log.
    if FileManager.default.fileExists(atPath: fixture.path + "-wal") {
      try FileManager.default.copyItem(atPath: fixture.path + "-wal", toPath: copy.path + "-wal")
    }

    let container = try PersistenceStoreFactory.makeContainer(storeURL: copy)

    #expect(
      try PersistenceStoreFactory.storedVersion(in: container)
        == PersistenceStoreFactory.currentSchemaVersion)
    let entries = try await makeRepository(container: container).historyEntries(matching: .all)
    #expect(entries.map(\.text) == [Self.entry.text])
  }

  private static let entry = HistoryEntry(
    id: LocalDataFixtures.fixtureID(72), text: "Kept across versions", language: .english,
    source: .phraseBank, createdAt: LocalDataFixtures.referenceDate)

  private func write<V: VersionedSchema>(
    _ version: V.Type, to name: String, rows: (ModelContext) -> Void
  ) throws {
    let url = Self.fixtureURL(name)
    for suffix in ["", "-wal", "-shm"] {
      try? FileManager.default.removeItem(atPath: url.path + suffix)
    }
    let schema = Schema(versionedSchema: version)
    let container = try ModelContainer(
      for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
    let context = ModelContext(container)
    rows(context)
    try context.save()
  }
}
