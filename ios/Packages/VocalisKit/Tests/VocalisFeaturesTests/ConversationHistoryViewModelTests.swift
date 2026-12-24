import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

@Suite("ConversationHistoryViewModel")
@MainActor
struct ConversationHistoryViewModelTests {
  private struct EchoExporter: HistoryExporting {
    func makeFile(for request: HistoryExportRequest) throws -> HistoryExportFile {
      let lines = request.entries.map(\.text) + [request.choices.includesSummary ? "S" : ""]
      return HistoryExportFile(
        data: Data(lines.joined(separator: "|").utf8),
        fileName: "x.\(request.choices.format.fileExtension)", format: request.choices.format)
    }
  }

  private let conversation = Conversation(
    title: "Landlord", startedAt: LocalDataFixtures.referenceDate,
    summary: ConversationSummary(topic: "Heating"))

  private func entry(_ index: UInt64, _ text: String, in conversationID: UUID?) -> HistoryEntry {
    HistoryEntry(
      id: LocalDataFixtures.historyID(index), text: text, language: .english, source: .text,
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(Double(index)),
      conversationID: conversationID)
  }

  private func makeModel() async -> (ConversationHistoryViewModel, FakeHistoryRepository) {
    let settings = FakeSettingsRepository(
      settings: AppSettings(
        isHistoryEnabled: true, profile: LocalDataFixtures.defaultSettings.profile))
    let history = FakeHistoryRepository(
      settings: settings,
      entries: [
        entry(1, "Cold", in: conversation.id), entry(2, "Thanks", in: conversation.id),
        entry(3, "Water", in: nil),
      ],
      conversations: [conversation])
    let model = ConversationHistoryViewModel(
      historyRepository: history, settingsRepository: settings,
      conversationRepository: history, exporter: EchoExporter())
    await model.load()
    return (model, history)
  }

  @Test func deletingHidesAtOnceAndWritesOnlyWhenUndoGoes() async {
    let (model, history) = await makeModel()
    await model.delete(.entry(LocalDataFixtures.historyID(3)))
    #expect(model.groups().count == 1)
    #expect(await history.storedTexts().count == 3)
    model.undoDeletion()
    #expect(model.groups().count == 2)

    await model.delete(.entry(LocalDataFixtures.historyID(3)))
    await model.commitPendingDeletion()
    #expect(model.pendingDeletion == nil)
    #expect(await history.storedTexts() == ["Thanks", "Cold"])
  }

  @Test func theNextDeletionWritesTheOneBefore() async {
    let (model, history) = await makeModel()
    await model.delete(.entry(LocalDataFixtures.historyID(1)))
    await model.delete(.entry(LocalDataFixtures.historyID(2)))
    #expect(await history.storedTexts() == ["Water", "Thanks"])
    #expect(model.pendingDeletion == .entry(LocalDataFixtures.historyID(2)))
  }

  @Test func deletingAConversationRemovesRecordAndSentences() async throws {
    let (model, history) = await makeModel()
    let group = try #require(model.groups().first { $0.conversationID == conversation.id })
    await model.delete(group.deletion)
    await model.commitPendingDeletion()
    #expect(await history.storedTexts() == ["Water"])
    #expect(model.conversations.isEmpty)
    #expect(model.error == nil)
  }

  @Test func deletingTheSummaryKeepsTheSentences() async {
    let (model, history) = await makeModel()
    await model.delete(.summary(conversationID: conversation.id))
    await model.commitPendingDeletion()
    #expect(model.conversations.first?.summary == nil)
    #expect(await history.storedTexts().count == 3)
  }

  @Test func exportTakesTheWholeConversationAndStartsWithoutSummary() async throws {
    let (model, _) = await makeModel()
    model.searchText = "cold"
    let group = try #require(model.groups().first)
    await model.startExport(of: group)
    var choices = model.exportChoices
    #expect(!choices.includesSummary)
    #expect(model.exportFile?.data == Data("Cold|Thanks|".utf8))
    choices.includesSummary = true
    choices.format = .markdown
    model.setExportChoices(choices)
    #expect(model.exportFile?.fileName == "x.md")
    #expect(model.exportFile?.data == Data("Cold|Thanks|S".utf8))
    model.endExport()
    await model.startExport(of: group)
    #expect(!model.exportChoices.includesSummary)
  }

  @Test func temporaryExportFileIsWrittenAndRemoved() throws {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    let file = HistoryExportFile(data: Data("a".utf8), fileName: "a.md", format: .markdown)
    let url = try HistoryExportTemporaryFiles.write(file, in: directory)
    #expect(try Data(contentsOf: url) == file.data)
    HistoryExportTemporaryFiles.removeAll(in: directory)
    #expect(!FileManager.default.fileExists(atPath: url.path))
  }
}
