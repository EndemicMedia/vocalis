import Foundation

/// Result of ``ConversationRepository/saveConversation(_:)``.
public enum ConversationSaveResult: Hashable, Sendable {
  /// History is on; the conversation was stored.
  case saved

  /// History is off (FR-066). Nothing was stored, and so no summary.
  case historyDisabled
}

/// Conversation records next to the history entries of the same store.
///
/// A conformer is also the ``HistoryRepository`` of that store, so the history
/// switch, atomic writes and these rules are shared:
/// - ``HistoryRepository/clearHistory()`` also deletes every conversation.
/// - Retention that drops the last entry of a conversation drops its record.
/// - Deleting a single entry keeps the record.
/// - Errors and logs carry no content (NFR-023).
public protocol ConversationRepository: AppService {
  /// Every conversation, newest first.
  func conversations() async throws(RepositoryError) -> [Conversation]

  /// Inserts the conversation, or replaces the one with the same ID.
  ///
  /// - Throws: validation errors of ``Conversation/validate()`` (checked
  ///   whether or not history is on), or a store error.
  @discardableResult
  func saveConversation(_ conversation: Conversation) async throws(RepositoryError)
    -> ConversationSaveResult

  /// Deletes the conversation record and every entry that belongs to it, in
  /// one write.
  ///
  /// - Throws: ``RepositoryError/notFound(id:)`` when there is neither.
  func deleteConversation(id: UUID) async throws(RepositoryError)
}
