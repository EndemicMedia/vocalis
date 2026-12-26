import Foundation
import SwiftData
import VocalisContracts

// MARK: - HistoryRepository

extension SwiftDataRepository {
  public func historyEntries(
    matching filter: HistoryFilter
  ) throws(RepositoryError) -> [HistoryEntry] {
    let context = ModelContext(container)
    let records = try historyRecords(in: context)
    var entries: [HistoryEntry] = []
    for record in records {
      entries.append(try historyEntry(from: record))
    }
    return entries.filter(filter.includes).sorted(by: HistoryEntry.precedesInList)
  }

  @discardableResult
  public func appendHistoryEntry(
    _ draft: HistoryDraft
  ) throws(RepositoryError) -> HistoryAppendResult {
    try draft.validate()
    let result: HistoryAppendResult = try mutate { context throws(RepositoryError) in
      guard try isHistoryEnabled(in: context) else {
        return (.historyDisabled, false)
      }
      let entry = HistoryEntry(
        id: UUID(),
        text: draft.text,
        language: draft.language,
        source: draft.source,
        createdAt: draft.spokenAt ?? now(),
        inputText: draft.inputText,
        modelMetadata: draft.modelMetadata,
        isUserAuthored: draft.isUserAuthored,
        styleName: draft.styleName,
        conversationID: draft.conversationID,
        speaker: draft.speaker,
        heardText: draft.heardText
      )
      context.insert(VocalisSchemaV3.HistoryRecord(entry: entry))
      try trimHistory(in: context)
      return (.recorded(entry), true)
    }
    // Retention may have emptied a conversation. The entry is already saved,
    // so a failure here only leaves the pruning for the next delete.
    try? pruneSummaries()
    return result
  }

  public func deleteHistoryEntry(id: UUID) throws(RepositoryError) {
    try mutate { context throws(RepositoryError) in
      guard let record = try historyRecord(id: id, in: context) else {
        throw .notFound(id: id)
      }
      context.delete(record)
      return ((), true)
    }
    scrubAfterDelete()
  }

  public func clearHistory() throws(RepositoryError) {
    try mutate { context throws(RepositoryError) in
      let records = try historyRecords(in: context)
      let conversations = try conversationRecords(in: context)
      guard !records.isEmpty || !conversations.isEmpty else {
        return ((), false)
      }
      for record in records {
        context.delete(record)
      }
      for conversation in conversations {
        context.delete(conversation)
      }
      return ((), true)
    }
    try pruneSummaries()
    scrubAfterDelete()
  }

  /// Deletes the oldest entries beyond ``historyRetentionLimit`` in the same
  /// context (and therefore the same save) as the append.
  func trimHistory(in context: ModelContext) throws(RepositoryError) {
    let records = try historyRecords(in: context)
    guard records.count > historyRetentionLimit else {
      return
    }
    var ordered: [(record: VocalisSchemaV3.HistoryRecord, entry: HistoryEntry)] = []
    for record in records {
      ordered.append((record, try historyEntry(from: record)))
    }
    ordered.sort { HistoryEntry.precedesInList($0.entry, $1.entry) }
    let kept = Set(ordered.prefix(historyRetentionLimit).compactMap { $0.entry.conversationID })
    var emptied: Set<UUID> = []
    for item in ordered.dropFirst(historyRetentionLimit) {
      context.delete(item.record)
      if let id = item.entry.conversationID, !kept.contains(id) {
        emptied.insert(id)
      }
    }
    guard !emptied.isEmpty else {
      return
    }
    for conversation in try conversationRecords(in: context) where emptied.contains(conversation.id)
    {
      context.delete(conversation)
    }
  }
}
