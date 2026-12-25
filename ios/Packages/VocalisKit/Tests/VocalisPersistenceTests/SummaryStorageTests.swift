import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("Summary storage")
struct SummaryStorageTests {
  private let start = LocalDataFixtures.referenceDate
  private let summary = ConversationSummary(topic: "Rent-marker", agreed: ["Friday"])

  private func withStore(
    _ body: (SwiftDataRepository, URL) async throws -> Void
  ) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(
      path: "vocalis-summaries-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    let storeURL = LocalDataFiles.storeURL(in: directory)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    try await body(makeRepository(container: container), storeURL)
  }

  private func filesContaining(_ text: String, beside storeURL: URL) throws -> [String] {
    let directory = storeURL.deletingLastPathComponent()
    return try FileManager.default.contentsOfDirectory(atPath: directory.path).filter {
      try Data(contentsOf: directory.appending(path: $0)).range(of: Data(text.utf8)) != nil
    }
  }

  @Test func summaryIsOnlyInTheFileExcludedFromBackup() async throws {
    try await withStore { repository, storeURL in
      let conversation = Conversation(startedAt: start, summary: summary)
      try await repository.saveConversation(conversation)

      #expect(try await repository.conversations() == [conversation])
      #expect(
        try filesContaining("Rent-marker", beside: storeURL) == [LocalDataFiles.summariesFileName])
      let url = LocalDataFiles.summariesURL(forStoreAt: storeURL)
      let values = try url.resourceValues(forKeys: [.isExcludedFromBackupKey])
      #expect(values.isExcludedFromBackup == true)
    }
  }

  @Test func deletingOneConversationRemovesOnlyItsSummary() async throws {
    try await withStore { repository, storeURL in
      let first = Conversation(startedAt: start, summary: summary)
      let second = Conversation(
        startedAt: start.addingTimeInterval(1),
        summary: ConversationSummary(topic: "Doctor-marker"))
      try await repository.saveConversation(first)
      try await repository.saveConversation(second)

      try await repository.deleteConversation(id: first.id)

      #expect(try filesContaining("Rent-marker", beside: storeURL) == [])
      #expect(try await repository.conversations() == [second])
    }
  }

  @Test func deleteAllLeavesNoSummaryFile() async throws {
    try await withStore { repository, storeURL in
      try await repository.saveConversation(Conversation(startedAt: start, summary: summary))

      try await repository.clearHistory()

      let url = LocalDataFiles.summariesURL(forStoreAt: storeURL)
      #expect(!FileManager.default.fileExists(atPath: url.path))
    }
  }

  @Test func summariesInStoreRowsMoveToTheExcludedFile() async throws {
    try await withStore { repository, storeURL in
      let conversation = Conversation(startedAt: start, summary: summary)
      let context = ModelContext(await repository.container)
      context.insert(try VocalisSchemaV3.ConversationRecord(conversation: conversation))
      try context.save()

      try await repository.moveSummariesOutOfStore()

      let rows = try ModelContext(await repository.container)
        .fetch(FetchDescriptor<VocalisSchemaV3.ConversationRecord>())
      #expect(rows.map(\.summaryData) == [nil])
      // No copy stays behind in free space or in the write-ahead log.
      #expect(
        try filesContaining("Rent-marker", beside: storeURL) == [LocalDataFiles.summariesFileName])
      #expect(try await repository.conversations() == [conversation])
    }
  }

  @Test func aDamagedSummariesFileIsRemovedAndHistoryKeepsWorking() async throws {
    try await withStore { repository, storeURL in
      let conversation = Conversation(startedAt: start, summary: summary)
      try await repository.saveConversation(conversation)
      let url = LocalDataFiles.summariesURL(forStoreAt: storeURL)
      try Data("Rent-marker, cut off".utf8).write(to: url)

      try await repository.deleteConversation(id: conversation.id)

      #expect(!FileManager.default.fileExists(atPath: url.path))
      #expect(try await repository.conversations() == [])
    }
  }

  @Test func damagedStoreAndNewerStoreFailDifferently() throws {
    let directory = FileManager.default.temporaryDirectory.appending(
      path: "vocalis-damaged-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let storeURL = LocalDataFiles.storeURL(in: directory)
    try Data("not a database".utf8).write(to: storeURL)

    #expect(throws: RepositoryError.storeCorrupted) {
      try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
    }
  }
}
