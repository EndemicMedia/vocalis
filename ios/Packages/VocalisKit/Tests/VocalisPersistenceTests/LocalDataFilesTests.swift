import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("Local data files and protection")
struct LocalDataFilesTests {
  @Test func storeDirectoryAndStoreFilesCarryTheAppProtectionClass() throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let storeFileURL = storeURL(in: directory)

    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeFileURL)
    _ = container

    #expect(try LocalDataFiles.protectionClass(of: directory) == LocalDataFiles.protection)
    #expect(try LocalDataFiles.protectionClass(of: storeFileURL) == LocalDataFiles.protection)
    let sidecars = LocalDataFiles.sidecarURLs(forStoreAt: storeFileURL).filter {
      FileManager.default.fileExists(atPath: $0.path)
    }
    #expect(!sidecars.isEmpty)
    for sidecar in sidecars {
      #expect(try LocalDataFiles.protectionClass(of: sidecar) == LocalDataFiles.protection)
    }
  }

  @Test func seedStateFileIsCreatedAndRewrittenWithProtection() throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let stateURL = LocalDataFiles.seedStateURL(forStoreAt: storeURL(in: directory))
    let stateFile = SeedStateFile(url: stateURL)

    try stateFile.save(SeedState(version: 1, installedIDs: []))
    #expect(try LocalDataFiles.protectionClass(of: stateURL) == LocalDataFiles.protection)
    #expect(try LocalDataFiles.protectionClass(of: directory) == LocalDataFiles.protection)

    try stateFile.save(SeedState(version: 2, installedIDs: [UUID()]))
    #expect(try LocalDataFiles.protectionClass(of: stateURL) == LocalDataFiles.protection)
    #expect(try stateFile.load()?.version == 2)
  }

  @Test func deleteAllRemovesStoreSidecarsAndSeedStateButKeepsOtherFiles() throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let storeFileURL = storeURL(in: directory)
    try installSeedsAndReleaseStore(at: storeFileURL)
    let unrelated = directory.appending(path: "Keep.txt", directoryHint: .notDirectory)
    try Data("keep".utf8).write(to: unrelated)
    #expect(
      FileManager.default.fileExists(
        atPath: LocalDataFiles.seedStateURL(forStoreAt: storeFileURL).path
      )
    )

    let removed = try LocalDataFiles.deleteAll(forStoreAt: storeFileURL)

    #expect(!removed.isEmpty)
    for url in LocalDataFiles.appWrittenURLs(forStoreAt: storeFileURL) {
      #expect(!FileManager.default.fileExists(atPath: url.path))
    }
    #expect(FileManager.default.fileExists(atPath: unrelated.path))
  }

  @Test func deletingPhrasesAndHistoryRemovesTheirRows() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let phrase = try await repository.addPhrase(
      PhraseContent(text: "Water, please.", language: .english),
      source: .authored,
      isFavorite: false
    )
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Water, please.", language: .english, source: .text)
    )
    #expect(try storedPhraseCount(in: container) == 1)
    #expect(try storedHistoryCount(in: container) == 1)

    _ = try await repository.deletePhrase(id: phrase.id)
    try await repository.clearHistory()

    #expect(try storedPhraseCount(in: container) == 0)
    #expect(try storedHistoryCount(in: container) == 0)
  }

  /// Seeds a file store and lets the container deallocate before the caller
  /// deletes its files.
  private func installSeedsAndReleaseStore(at storeFileURL: URL) throws {
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeFileURL)
    let installer = SeedInstaller(
      stateStore: SeedStateFile(
        url: LocalDataFiles.seedStateURL(forStoreAt: storeFileURL)
      )
    )
    _ = try installer.installIfNeeded(into: container)
  }
}
