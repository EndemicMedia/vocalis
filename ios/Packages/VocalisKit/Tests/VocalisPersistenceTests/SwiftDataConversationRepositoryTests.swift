import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("SwiftData conversations")
struct SwiftDataConversationRepositoryTests {
  private let start = LocalDataFixtures.referenceDate

  private func draft(_ text: String, in id: UUID?, at offset: TimeInterval) -> HistoryDraft {
    HistoryDraft(
      text: text, language: .english, source: .speech,
      spokenAt: start.addingTimeInterval(offset), conversationID: id,
      speaker: .ownVoice, heardText: "\(text) heard")
  }

  @Test func entriesAndSummaryRoundTripAndAreReplacedByID() async throws {
    let repository = makeRepository(
      container: try PersistenceStoreFactory.makeInMemoryContainer())
    var conversation = Conversation(
      title: "Landlord", startedAt: start,
      summary: ConversationSummary(topic: "Rent", agreed: ["Friday"]))
    #expect(try await repository.saveConversation(conversation) == .saved)
    conversation.title = "Flat"
    try await repository.saveConversation(conversation)
    #expect(try await repository.conversations() == [conversation])

    try await repository.appendHistoryEntry(draft("Hello", in: conversation.id, at: 1))
    let entry = try #require(try await repository.allHistoryEntries().first)
    #expect(entry.conversationID == conversation.id)
    #expect(entry.speaker == .ownVoice)
    #expect(entry.heardText == "Hello heard")
  }

  @Test func historyOffStoresNoConversation() async throws {
    let repository = makeRepository(
      container: try PersistenceStoreFactory.makeInMemoryContainer())
    _ = try await repository.setHistoryEnabled(false)
    let result = try await repository.saveConversation(Conversation(startedAt: start))
    #expect(result == .historyDisabled)
    #expect(try await repository.conversations() == [])
  }

  @Test func deleteAndClearRemoveRecordsAndEntries() async throws {
    let repository = makeRepository(
      container: try PersistenceStoreFactory.makeInMemoryContainer())
    let first = Conversation(startedAt: start)
    let second = Conversation(startedAt: start.addingTimeInterval(10))
    try await repository.saveConversation(first)
    try await repository.saveConversation(second)
    try await repository.appendHistoryEntry(draft("One", in: first.id, at: 1))
    try await repository.appendHistoryEntry(draft("Two", in: second.id, at: 11))

    try await repository.deleteConversation(id: first.id)
    #expect(try await repository.conversations() == [second])
    #expect(try await repository.allHistoryEntries().map(\.text) == ["Two"])
    await expectError(.notFound(id: first.id)) {
      try await repository.deleteConversation(id: first.id)
    }

    try await repository.clearHistory()
    #expect(try await repository.conversations() == [])
    #expect(try await repository.allHistoryEntries() == [])
  }

  @Test func retentionDropsTheRecordOfAnEmptiedConversation() async throws {
    let repository = makeRepository(
      container: try PersistenceStoreFactory.makeInMemoryContainer(), retentionLimit: 1)
    let old = Conversation(startedAt: start)
    try await repository.saveConversation(old)
    try await repository.appendHistoryEntry(draft("Old", in: old.id, at: 1))
    try await repository.appendHistoryEntry(draft("New", in: nil, at: 2))
    #expect(try await repository.conversations() == [])
  }
}
