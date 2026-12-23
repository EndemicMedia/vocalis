import Foundation
import SwiftData
import VocalisContracts

// MARK: - ConversationRepository

extension SwiftDataRepository {
  public func conversations() throws(RepositoryError) -> [Conversation] {
    let context = ModelContext(container)
    var conversations: [Conversation] = []
    for record in try conversationRecords(in: context) {
      guard let conversation = record.conversation else {
        throw .storeCorrupted
      }
      conversations.append(conversation)
    }
    return conversations.sorted(by: Conversation.precedesInList)
  }

  @discardableResult
  public func saveConversation(
    _ conversation: Conversation
  ) throws(RepositoryError) -> ConversationSaveResult {
    try conversation.validate()
    return try mutate { context throws(RepositoryError) in
      guard try isHistoryEnabled(in: context) else {
        return (.historyDisabled, false)
      }
      let replacement: VocalisSchemaV3.ConversationRecord
      do {
        replacement = try VocalisSchemaV3.ConversationRecord(conversation: conversation)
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
        record.summaryData = replacement.summaryData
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
