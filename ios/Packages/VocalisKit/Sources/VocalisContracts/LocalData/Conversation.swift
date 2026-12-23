import Foundation

/// What was discussed, written from the user's side.
///
/// This is the only trace of another person's words that is ever stored: their
/// sentences stay in memory and are dropped when the conversation ends
/// (`18-conversation-assistant.md`, section 7.3). An empty part is left out,
/// never guessed.
public struct ConversationSummary: Hashable, Sendable, Codable {
  /// What the conversation was about.
  public var topic: String?

  /// What was agreed.
  public var agreed: [String]

  /// What the user said they would do.
  public var userPromised: [String]

  /// Questions still open.
  public var openQuestions: [String]

  /// Creates a summary.
  public init(
    topic: String? = nil,
    agreed: [String] = [],
    userPromised: [String] = [],
    openQuestions: [String] = []
  ) {
    self.topic = topic
    self.agreed = agreed
    self.userPromised = userPromised
    self.openQuestions = openQuestions
  }

  /// Whether no part has any content.
  public var isEmpty: Bool {
    topic == nil && agreed.isEmpty && userPromised.isEmpty && openQuestions.isEmpty
  }

  /// Checks every present part against the shared text rule.
  public func validate() throws(RepositoryError) {
    if let topic {
      try ContentLimits.validate(topic)
    }
    for item in agreed + userPromised + openQuestions {
      try ContentLimits.validate(item)
    }
  }
}

/// One conversation: what groups history entries together.
///
/// Entries point to it through ``HistoryEntry/conversationID``. The record can
/// be saved after its entries (for example when the conversation ends), and
/// entries without a conversation are "single phrases". There is deliberately
/// no field for another person's words.
public struct Conversation: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity, chosen by the caller when the conversation starts.
  public let id: UUID

  /// Title, or `nil` when the user never named it.
  public var title: String?

  /// Who it was with, as the user labelled them, or `nil`.
  public var partnerLabel: String?

  /// When the conversation started.
  public var startedAt: Date

  /// When it ended, or `nil` while it runs or when it was never ended.
  public var endedAt: Date?

  /// Summary, or `nil` when there is none.
  public var summary: ConversationSummary?

  /// Creates a conversation.
  public init(
    id: UUID = UUID(),
    title: String? = nil,
    partnerLabel: String? = nil,
    startedAt: Date,
    endedAt: Date? = nil,
    summary: ConversationSummary? = nil
  ) {
    self.id = id
    self.title = title
    self.partnerLabel = partnerLabel
    self.startedAt = startedAt
    self.endedAt = endedAt
    self.summary = summary
  }

  /// Checks ``title``, ``partnerLabel`` and ``summary``.
  public func validate() throws(RepositoryError) {
    for label in [title, partnerLabel].compactMap(\.self) {
      try ContentLimits.validate(label, maximumLength: ContentLimits.maximumDisplayNameLength)
    }
    try summary?.validate()
  }

  /// Newest ``startedAt`` first, ties broken by ``id`` (descending).
  public static func precedesInList(_ lhs: Conversation, _ rhs: Conversation) -> Bool {
    if lhs.startedAt != rhs.startedAt {
      return lhs.startedAt > rhs.startedAt
    }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}

/// One row of the grouped history list.
public struct HistoryGroup: Identifiable, Hashable, Sendable {
  /// What the entries have in common.
  public enum Kind: Hashable, Sendable {
    /// Entries of one conversation; `record` is `nil` when none was saved.
    case conversation(id: UUID, record: Conversation?)

    /// Entries outside any conversation, one group per calendar day.
    case singlePhrases(day: Date)
  }

  /// What the entries have in common.
  public let kind: Kind

  /// Entries in the order they were said, oldest first.
  public let entries: [HistoryEntry]

  /// Creates a group.
  public init(kind: Kind, entries: [HistoryEntry]) {
    self.kind = kind
    self.entries = entries
  }

  /// Stable identity for lists.
  public var id: String {
    switch kind {
    case .conversation(let id, _):
      return "conversation-\(id.uuidString)"
    case .singlePhrases(let day):
      return "single-\(Int(day.timeIntervalSince1970))"
    }
  }

  /// When something last happened in this group.
  public var latestActivity: Date {
    var dates = entries.map(\.createdAt)
    if case .conversation(_, let record?) = kind {
      dates.append(record.endedAt ?? record.startedAt)
    }
    return dates.max() ?? .distantPast
  }

  /// Groups `entries` by conversation; the rest by day in `calendar`.
  ///
  /// Entries are never guessed into a conversation. A saved conversation with
  /// no entries still appears. Groups are newest first.
  public static func grouping(
    entries: [HistoryEntry],
    conversations: [Conversation],
    calendar: Calendar = .current
  ) -> [HistoryGroup] {
    var byConversation: [UUID: [HistoryEntry]] = [:]
    var byDay: [Date: [HistoryEntry]] = [:]
    for entry in entries.sorted(by: HistoryEntry.precedesInList).reversed() {
      if let id = entry.conversationID {
        byConversation[id, default: []].append(entry)
      } else {
        byDay[calendar.startOfDay(for: entry.createdAt), default: []].append(entry)
      }
    }
    var groups: [HistoryGroup] = []
    var records: [UUID: Conversation] = [:]
    for conversation in conversations {
      records[conversation.id] = conversation
    }
    for id in Set(byConversation.keys).union(records.keys) {
      groups.append(
        HistoryGroup(
          kind: .conversation(id: id, record: records[id]),
          entries: byConversation[id] ?? []))
    }
    for (day, dayEntries) in byDay {
      groups.append(HistoryGroup(kind: .singlePhrases(day: day), entries: dayEntries))
    }
    return groups.sorted {
      if $0.latestActivity != $1.latestActivity {
        return $0.latestActivity > $1.latestActivity
      }
      return $0.id > $1.id
    }
  }
}
