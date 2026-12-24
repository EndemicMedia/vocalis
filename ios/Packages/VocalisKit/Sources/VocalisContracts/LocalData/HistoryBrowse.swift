import Foundation

/// Something the user deleted in History that can still be undone.
///
/// The screen hides it at once; the repository is written only when Undo goes
/// away (`20-ui-specification.md`, section 6.6).
public enum HistoryDeletion: Hashable, Sendable {
  /// One sentence.
  case entry(UUID)

  /// A whole conversation, or one day of single phrases. `conversationID` is
  /// `nil` for single phrases.
  case group(id: String, conversationID: UUID?, entryIDs: Set<UUID>)

  /// The summary of a conversation; its sentences stay.
  case summary(conversationID: UUID)

  /// Whether the sentence with `id` is deleted by this.
  public func removes(entry id: UUID) -> Bool {
    switch self {
    case .entry(let entryID): entryID == id
    case .group(_, _, let entryIDs): entryIDs.contains(id)
    case .summary: false
    }
  }
}

/// One group of the history list as the screen shows it.
public struct HistoryBrowseGroup: Identifiable, Hashable, Sendable {
  /// Every sentence of the group that is not deleted. Export uses this.
  public let group: HistoryGroup

  /// The sentences to show: all of them, or only those matching the search.
  public let shownEntries: [HistoryEntry]

  public init(group: HistoryGroup, shownEntries: [HistoryEntry]) {
    self.group = group
    self.shownEntries = shownEntries
  }

  public var id: String { group.id }

  /// The saved conversation record, when there is one.
  public var record: Conversation? {
    if case .conversation(_, let record) = group.kind { return record }
    return nil
  }

  /// `nil` for single phrases.
  public var conversationID: UUID? {
    if case .conversation(let id, _) = group.kind { return id }
    return nil
  }

  /// When the group started: the record's start, else the first sentence, else
  /// the day of single phrases.
  public var startedAt: Date {
    if let record { return record.startedAt }
    if let first = group.entries.first { return first.createdAt }
    if case .singlePhrases(let day) = group.kind { return day }
    return .distantPast
  }

  /// Whole minutes of an ended conversation, at least 1; else `nil`.
  public var durationMinutes: Int? {
    guard let record, let end = record.endedAt else { return nil }
    return max(1, Int((end.timeIntervalSince(record.startedAt) / 60).rounded()))
  }

  /// The deletion that removes this whole group.
  public var deletion: HistoryDeletion {
    .group(id: id, conversationID: conversationID, entryIDs: Set(group.entries.map(\.id)))
  }
}

/// The pure rules of the history screen: grouping, deletions and search.
public enum HistoryBrowse {
  /// The groups to list, newest first.
  ///
  /// - Parameters:
  ///   - deletions: Deleted items that must no longer show.
  ///   - query: A group whose title, partner or summary matches keeps all its
  ///     sentences; otherwise only the matching sentences, and a group with
  ///     none is left out.
  public static func groups(
    entries: [HistoryEntry],
    conversations: [Conversation],
    deletions: [HistoryDeletion] = [],
    query: SearchQuery = .everything,
    calendar: Calendar = .current
  ) -> [HistoryBrowseGroup] {
    var deletedConversations: Set<UUID> = []
    var deletedSummaries: Set<UUID> = []
    for deletion in deletions {
      switch deletion {
      case .group(_, let id?, _): deletedConversations.insert(id)
      case .summary(let id): deletedSummaries.insert(id)
      case .entry, .group(_, nil, _): break
      }
    }
    let keptEntries = entries.filter { entry in
      !deletions.contains { $0.removes(entry: entry.id) }
    }
    let keptConversations: [Conversation] = conversations.compactMap { conversation in
      guard !deletedConversations.contains(conversation.id) else { return nil }
      var copy = conversation
      if deletedSummaries.contains(copy.id) { copy.summary = nil }
      return copy
    }
    let all = HistoryGroup.grouping(
      entries: keptEntries, conversations: keptConversations, calendar: calendar)
    return all.compactMap { group in
      var names: [String] = []
      if case .conversation(_, let record?) = group.kind {
        names += [record.title, record.partnerLabel, record.summary?.topic].compactMap(\.self)
        if let summary = record.summary {
          names += summary.agreed + summary.userPromised + summary.openQuestions
        }
      }
      if query.isEmpty || names.contains(where: { query.matches($0) }) {
        return HistoryBrowseGroup(group: group, shownEntries: group.entries)
      }
      let matching = group.entries.filter {
        query.matches(any: [$0.text, $0.heardText, $0.inputText].compactMap(\.self))
      }
      guard !matching.isEmpty else { return nil }
      return HistoryBrowseGroup(group: group, shownEntries: matching)
    }
  }

  /// "2026-12-23" in `calendar`'s time zone.
  public static func dayKey(_ date: Date, calendar: Calendar) -> String {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = calendar.timeZone
    let parts = gregorian.dateComponents([.year, .month, .day], from: date)
    func padded(_ value: Int?, _ width: Int) -> String {
      let digits = String(value ?? 0)
      return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }
    return "\(padded(parts.year, 4))-\(padded(parts.month, 2))-\(padded(parts.day, 2))"
  }
}
