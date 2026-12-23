import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("Conversations: grouping, fields and fake repository")
struct ConversationContractTests {
  private let start = LocalDataFixtures.referenceDate

  private func entry(_ index: UInt64, _ offset: TimeInterval, _ id: UUID?) -> HistoryEntry {
    HistoryEntry(
      id: LocalDataFixtures.historyID(index), text: "Line \(index)", language: .english,
      source: .text, createdAt: start.addingTimeInterval(offset), conversationID: id)
  }

  private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
  }

  @Test func groupsByConversationAndSinglePhrasesByDay() {
    let conversation = Conversation(id: LocalDataFixtures.fixtureID(1), startedAt: start)
    let unsaved = LocalDataFixtures.fixtureID(2)
    let groups = HistoryGroup.grouping(
      entries: [
        entry(1, 0, nil), entry(2, 86_400 * 2, nil), entry(3, 120, conversation.id),
        entry(4, 60, conversation.id), entry(5, 86_400 * 3, unsaved),
      ],
      conversations: [conversation],
      calendar: utc)
    #expect(
      groups.map { $0.entries.map(\.text) } == [
        ["Line 5"], ["Line 2"], ["Line 4", "Line 3"], ["Line 1"],
      ])
    #expect(groups[0].kind == .conversation(id: unsaved, record: nil))
    #expect(groups[2].kind == .conversation(id: conversation.id, record: conversation))
  }

  @Test func savedConversationWithoutEntriesStillAppears() {
    let conversation = Conversation(startedAt: start)
    let groups = HistoryGroup.grouping(entries: [], conversations: [conversation])
    #expect(groups.map(\.entries) == [[]])
  }

  @Test func newFieldsSurviveCodingAndOldPayloadsDefault() throws {
    let full = HistoryEntry(
      id: LocalDataFixtures.historyID(1), text: "Hi", language: .english, source: .speech,
      createdAt: start, conversationID: LocalDataFixtures.fixtureID(3), speaker: .ownVoice,
      heardText: "hi")
    let data = try JSONEncoder().encode(full)
    #expect(try JSONDecoder().decode(HistoryEntry.self, from: data) == full)

    let old = try JSONEncoder().encode(entry(1, 0, nil))
    let text = String(decoding: old, as: UTF8.self)
    #expect(!text.contains("speaker"))
    #expect(try JSONDecoder().decode(HistoryEntry.self, from: old).speaker == .appVoice)
  }

  @Test func selectionCarriesConversationFieldsToTheDraft() throws {
    let id = LocalDataFixtures.fixtureID(4)
    let selection = CandidateSelection(
      candidate: Candidate(text: "Yes", isUserAuthored: true), inputText: "yes",
      language: .english, spokenAt: start, conversationID: id, speaker: .ownVoice,
      heardText: "yeah")
    let draft = selection.historyDraft()
    #expect(draft.conversationID == id)
    #expect(draft.speaker == .ownVoice)
    #expect(draft.heardText == "yeah")

    var blank = selection
    blank.heardText = "  "
    #expect(throws: RepositoryError.emptyText) { try blank.validate() }
  }

  @Test func fakeSharesHistorySwitchDeleteAndClear() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings, entries: [])
    let conversation = Conversation(startedAt: start)
    #expect(try await repository.saveConversation(conversation) == .saved)
    try await repository.appendHistoryEntry(
      HistoryDraft(
        text: "Hi", language: .english, source: .text, conversationID: conversation.id))
    try await repository.deleteConversation(id: conversation.id)
    #expect(try await repository.conversations() == [])
    #expect(try await repository.allHistoryEntries() == [])

    try await repository.saveConversation(conversation)
    try await repository.clearHistory()
    #expect(try await repository.conversations() == [])

    _ = try await settings.setHistoryEnabled(false)
    #expect(try await repository.saveConversation(conversation) == .historyDisabled)
    #expect(try await repository.conversations() == [])
  }

  @Test func fakeRetentionDropsTheRecordOfAnEmptiedConversation() async throws {
    let repository = FakeHistoryRepository(entries: [], retentionLimit: 1)
    let conversation = Conversation(startedAt: start)
    try await repository.saveConversation(conversation)
    try await repository.appendHistoryEntry(
      HistoryDraft(
        text: "Old", language: .english, source: .text, conversationID: conversation.id))
    try await repository.appendHistoryEntry(
      HistoryDraft(text: "New", language: .english, source: .text))
    #expect(try await repository.conversations() == [])
  }
}
