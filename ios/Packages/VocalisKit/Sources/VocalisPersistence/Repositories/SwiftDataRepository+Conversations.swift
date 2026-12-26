import Foundation
import SwiftData
import VocalisContracts

// MARK: - ConversationRepository

extension SwiftDataRepository {
  public func conversations() throws(RepositoryError) -> [Conversation] {
    let context = ModelContext(container)
    var conversations: [Conversation] = []
    let summaries = try storedSummaries()
    for record in try conversationRecords(in: context) {
      guard var conversation = record.conversation else {
        throw .storeCorrupted
      }
      // Rows written before the summaries file still carry their own.
      conversation.summary = summaries[conversation.id] ?? conversation.summary
      conversations.append(conversation)
    }
    return conversations.sorted(by: Conversation.precedesInList)
  }

  @discardableResult
  public func saveConversation(
    _ conversation: Conversation
  ) throws(RepositoryError) -> ConversationSaveResult {
    try conversation.validate()
    guard try isHistoryEnabled(in: ModelContext(container)) else {
      return .historyDisabled
    }
    let previous = try storedSummaries()
    var summaries = previous
    summaries[conversation.id] = conversation.summary
    try storeSummaries(summaries)
    do throws(RepositoryError) {
      return try writeRecord(of: conversation)
    } catch {
      try storeSummaries(previous)
      throw error
    }
  }

  /// The row never holds the summary.
  private func writeRecord(
    of conversation: Conversation
  ) throws(RepositoryError) -> ConversationSaveResult {
    var row = conversation
    row.summary = nil
    return try mutate { context throws(RepositoryError) in
      let replacement: VocalisSchemaV3.ConversationRecord
      do {
        replacement = try VocalisSchemaV3.ConversationRecord(conversation: row)
      } catch {
        throw .storageFailure
      }
      if let record = try conversationRecords(in: context).first(where: {
        $0.id == conversation.id
      }) {
        record.title = replacement.title
        record.partnerLabel = replacement.partnerLabel
        record.startedAt = replacement.startedAt
        record.endedAt = replacement.endedAt
        record.summaryData = nil
      } else {
        context.insert(replacement)
      }
      return (.saved, true)
    }
  }

  public func deleteConversation(id: UUID) throws(RepositoryError) {
    try mutate { context throws(RepositoryError) in
      let records = try conversationRecords(in: context).filter { $0.id == id }
      let entries = try historyRecords(in: context).filter { $0.conversationID == id }
      guard !records.isEmpty || !entries.isEmpty else {
        throw .notFound(id: id)
      }
      for record in records {
        context.delete(record)
      }
      for entry in entries {
        context.delete(entry)
      }
      return ((), true)
    }
    try pruneSummaries()
    scrubAfterDelete()
  }

  /// Every conversation row.
  func conversationRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV3.ConversationRecord] {
    do {
      return try context.fetch(FetchDescriptor<VocalisSchemaV3.ConversationRecord>())
    } catch {
      throw .storageFailure
    }
  }
}
