import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

/// Text the user deleted must not stay in the store files.
@Suite("Deleted text on disk")
struct DeletedTextScrubTests {
  private static let marker = "Heron-marker"

  private func withStore(_ body: (SwiftDataRepository, URL) async throws -> Void) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(
      path: "vocalis-scrub-\(UUID().uuidString)", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: directory) }
    let container = try PersistenceStoreFactory.makeContainer(
      storeURL: LocalDataFiles.storeURL(in: directory))
    try await body(makeRepository(container: container), directory)
  }

  private func filesContainingMarker(in directory: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: directory.path).filter {
      try Data(contentsOf: directory.appending(path: $0))
        .range(of: Data(Self.marker.utf8)) != nil
    }
  }

  private func append(
    to repository: SwiftDataRepository, conversationID: UUID? = nil
  ) async throws -> HistoryEntry {
    let result = try await repository.appendHistoryEntry(
      HistoryDraft(
        text: Self.marker, language: .english, source: .phraseBank,
        conversationID: conversationID))
    guard case .recorded(let entry) = result else {
      throw RepositoryError.storageFailure
    }
    return entry
  }

  @Test func deletingAnEntryRemovesItsText() async throws {
    try await withStore { repository, directory in
      let entry = try await append(to: repository)
      #expect(try !filesContainingMarker(in: directory).isEmpty)

      try await repository.deleteHistoryEntry(id: entry.id)

      #expect(try filesContainingMarker(in: directory) == [])
    }
  }

  @Test func clearingHistoryRemovesTheText() async throws {
    try await withStore { repository, directory in
      _ = try await append(to: repository)

      try await repository.clearHistory()

      #expect(try filesContainingMarker(in: directory) == [])
    }
  }

  @Test func deletingAConversationRemovesItsText() async throws {
    try await withStore { repository, directory in
      let conversation = Conversation(startedAt: LocalDataFixtures.referenceDate)
      try await repository.saveConversation(conversation)
      _ = try await append(to: repository, conversationID: conversation.id)

      try await repository.deleteConversation(id: conversation.id)

      #expect(try filesContainingMarker(in: directory) == [])
    }
  }
}
