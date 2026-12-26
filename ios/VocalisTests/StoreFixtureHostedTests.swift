import Foundation
import VocalisContracts
import VocalisPersistence
import XCTest

/// P2-6: the committed v1 and v2 stores open in the app's own process.
final class StoreFixtureHostedTests: XCTestCase {
  func testV1FixtureOpensAndKeepsItsHistory() async throws {
    try await assertFixtureOpens("v1")
  }

  func testV2FixtureOpensAndKeepsItsHistory() async throws {
    try await assertFixtureOpens("v2")
  }

  private func assertFixtureOpens(_ name: String) async throws {
    // A copy, because opening migrates the files in place.
    let directory = URL.temporaryDirectory.appending(
      path: "vocalis-fixture-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
    let copy = LocalDataFiles.storeURL(in: directory)
    let fixture = fixtureURL(name)
    try FileManager.default.copyItem(at: fixture, to: copy)
    // Rows not yet checkpointed live in the write-ahead log.
    try FileManager.default.copyItem(atPath: fixture.path + "-wal", toPath: copy.path + "-wal")

    let container = try PersistenceStoreFactory.makeContainer(storeURL: copy)

    XCTAssertEqual(
      try PersistenceStoreFactory.storedVersion(in: container),
      PersistenceStoreFactory.currentSchemaVersion)
    let entries = try await SwiftDataRepository(container: container)
      .historyEntries(matching: .all)
    XCTAssertEqual(entries.map(\.text), ["Kept across versions"])
    XCTAssertEqual(entries.map(\.source), [.phraseBank])
    XCTAssertEqual(entries.map(\.language), [.english])
    XCTAssertEqual(entries.map(\.conversationID), [nil])
    XCTAssertEqual(entries.map(\.heardText), [nil])
  }

  /// The simulator reads the checkout this file was built from.
  private func fixtureURL(_ name: String) -> URL {
    URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(path: "TestFixtures/local-data/\(name).store")
  }
}
