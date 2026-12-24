import Foundation
import Testing
import VocalisContracts

@Suite("HistoryBrowse")
struct HistoryBrowseTests {
  private static let start = Date(timeIntervalSince1970: 1_798_761_600)

  private static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
    return calendar
  }

  private let conversation = Conversation(
    title: "Landlord",
    startedAt: start,
    endedAt: start.addingTimeInterval(720),
    summary: ConversationSummary(topic: "The heating", agreed: ["Friday visit"]))

  private func entry(
    _ text: String, at offset: TimeInterval, in conversationID: UUID? = nil,
    heard: String? = nil
  ) -> HistoryEntry {
    HistoryEntry(
      id: UUID(), text: text, language: .english, source: .text,
      createdAt: Self.start.addingTimeInterval(offset), conversationID: conversationID,
      heardText: heard)
  }

  private func groups(
    _ entries: [HistoryEntry], deletions: [HistoryDeletion] = [], query: String = ""
  ) -> [HistoryBrowseGroup] {
    HistoryBrowse.groups(
      entries: entries, conversations: [conversation], deletions: deletions,
      query: SearchQuery(query), calendar: Self.calendar)
  }

  @Test func deletedSentenceLeavesAndUndoIsJustNotPassingIt() {
    let loose = entry("Water, please", at: 2000)
    #expect(groups([loose]).count == 2)
    #expect(
      groups([loose], deletions: [.entry(loose.id)]).map(\.conversationID) == [conversation.id])
    #expect(groups([loose]).first?.shownEntries == [loose])
  }

  @Test func deletedConversationTakesItsRecordAndSentences() {
    let said = entry("It is cold", at: 10, in: conversation.id)
    let all = groups([said])
    #expect(all.count == 1)
    #expect(groups([said], deletions: [all[0].deletion]).isEmpty)
  }

  @Test func deletedSummaryKeepsTheSentences() {
    let said = entry("It is cold", at: 10, in: conversation.id)
    let shown = groups([said], deletions: [.summary(conversationID: conversation.id)])
    #expect(shown.first?.record?.summary == nil)
    #expect(shown.first?.shownEntries == [said])
  }

  @Test func searchNarrowsSentencesUnlessTheConversationMatches() {
    let cold = entry("It is cold", at: 10, in: conversation.id)
    let thanks = entry("Thank you", at: 20, in: conversation.id, heard: "tanks you")
    #expect(groups([cold, thanks], query: "cold").first?.shownEntries == [cold])
    #expect(groups([cold, thanks], query: "tanks").first?.shownEntries == [thanks])
    #expect(groups([cold, thanks], query: "landlord").first?.shownEntries == [cold, thanks])
    #expect(groups([cold, thanks], query: "friday").first?.shownEntries == [cold, thanks])
    #expect(groups([cold, thanks], query: "zzz").isEmpty)
    // Export always gets the whole group.
    #expect(groups([cold, thanks], query: "cold").first?.group.entries == [cold, thanks])
  }

  @Test func durationAndDayKey() {
    #expect(groups([]).first?.durationMinutes == 12)
    #expect(HistoryBrowse.dayKey(Self.start, calendar: Self.calendar) == "2027-01-01")
  }
}
