import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("Candidate save wiring")
struct CandidateSaveContractTests {
  private func selection(
    text: String = "Could you repeat that?",
    modelMetadata: LLMModelMetadata? = V4Fixtures.modelMetadata,
    isUserAuthored: Bool = true
  ) -> CandidateSelection {
    CandidateSelection(
      candidate: Candidate(
        text: text, modelMetadata: modelMetadata, isUserAuthored: isUserAuthored),
      inputText: "repeat",
      language: .english,
      styleName: "concise",
      spokenAt: V4Fixtures.referenceDate
    )
  }

  @Test func selectionMapsEveryFieldToSpokenUtterance() {
    let selection = selection()
    let utterance = selection.spokenUtterance()
    #expect(utterance.selectedText == "Could you repeat that?")
    #expect(utterance.language == .english)
    #expect(utterance.inputSource == .text)
    #expect(utterance.spokenAt == V4Fixtures.referenceDate)
    #expect(utterance.modelMetadata == .localLLM(V4Fixtures.modelMetadata))
    #expect(utterance.modelMetadata.llmMetadata == V4Fixtures.modelMetadata)
    #expect(!utterance.modelMetadata.isNotApplicable)
    #expect(utterance.inputText == "repeat")
    #expect(utterance.styleName == "concise")
    #expect(utterance.isUserAuthored)
  }

  @Test func selectionWithoutModelUsesNotApplicable() {
    let selection = selection(modelMetadata: nil)
    #expect(selection.spokenUtterance().modelMetadata == .notApplicable)
    #expect(selection.spokenUtterance().modelMetadata.isNotApplicable)
    #expect(UtteranceModelMetadata.notApplicable.llmMetadata == nil)
  }

  @Test func historyDraftCarriesExpansionMetadata() {
    let selection = selection()
    let draft = selection.historyDraft()
    #expect(draft.text == selection.candidate.text)
    #expect(draft.language == .english)
    #expect(draft.source == .text)
    #expect(draft.spokenAt == V4Fixtures.referenceDate)
    #expect(draft.inputText == "repeat")
    #expect(draft.modelMetadata == .localLLM(V4Fixtures.modelMetadata))
    #expect(draft.isUserAuthored)
    #expect(draft.styleName == "concise")
  }

  @Test func phraseContentIsTheCandidateTextVerbatim() {
    let selection = selection(text: "  spaced text  ")
    #expect(selection.phraseContent() == PhraseContent(text: "  spaced text  ", language: .english))
  }

  @Test func validateChecksCandidateAndInputWithoutTrimming() throws {
    try selection().validate()
    #expect(throws: RepositoryError.emptyText) {
      try selection(text: " ").validate()
    }
    #expect(throws: RepositoryError.emptyText) {
      try CandidateSelection(
        candidate: Candidate(text: "Hi"),
        inputText: "\n",
        language: .english,
        spokenAt: V4Fixtures.referenceDate
      ).validate()
    }
  }

  @Test func historyRecordingExtensionRecordsExpansionMetadata() async throws {
    let historyRepository = FakeHistoryRepository()
    let recording = FakeHistoryRecording(repository: historyRepository)
    let selection = selection()

    let result = try await recording.record(selection)

    let entry = try #require(result.entry)
    #expect(entry.text == selection.candidate.text)
    #expect(entry.inputText == "repeat")
    #expect(entry.modelMetadata == .localLLM(V4Fixtures.modelMetadata))
    #expect(entry.isUserAuthored)
    #expect(entry.styleName == "concise")
    let entries = try await historyRepository.allHistoryEntries()
    #expect(entries == [entry])
  }

  @Test func phraseRepositoryExtensionSavesWithSavedFromUtteranceSource() async throws {
    let phrases = FakePhraseRepository()
    let selection = selection()

    let phrase = try await phrases.savePhrase(from: selection, isFavorite: true)

    #expect(phrase.text == selection.candidate.text)
    #expect(phrase.source == PhraseSaveSource.savedFromUtterance)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.isFavorite)
    let stored = try await phrases.allPhrases()
    #expect(stored == [phrase])
  }

  @Test func fakeCandidateSavingWiresHistoryAndPhraseBank() async throws {
    let settings = FakeSettingsRepository()
    let historyRepository = FakeHistoryRepository(settings: settings)
    let recording = FakeHistoryRecording(repository: historyRepository)
    let phrases = FakePhraseRepository()
    let saving = FakeCandidateSaving(
      historyRecording: recording, phraseRepository: phrases)
    let selection = selection()

    let historyResult = try await saving.recordInHistory(selection)
    let phrase = try await saving.saveAsPhrase(selection, isFavorite: true)

    #expect(historyResult.entry?.text == selection.candidate.text)
    #expect(historyResult.entry?.inputText == "repeat")
    #expect(phrase.source == .savedFromUtterance)
    #expect(await saving.recordedSelections == [selection])
    #expect(await saving.savedSelections == [selection])
    #expect(await saving.savedFavoriteFlags == [true])
    #expect(await saving.lastHistoryResult == historyResult)
    #expect(await saving.lastSavedPhrase == phrase)
    #expect(await saving.lastError == nil)
    let entries = try await historyRepository.allHistoryEntries()
    let stored = try await phrases.allPhrases()
    #expect(entries.count == 1)
    #expect(stored.count == 1)
  }

  @Test func fakeCandidateSavingKeepsDisabledHistoryAndPhraseSaveSeparate() async throws {
    let settings = FakeSettingsRepository()
    try await settings.setHistoryEnabled(false)
    let saving = FakeCandidateSaving(
      historyRecording: FakeHistoryRecording(repository: FakeHistoryRepository(settings: settings)),
      phraseRepository: FakePhraseRepository()
    )
    let selection = selection()

    let result = try await saving.recordInHistory(selection)
    let phrase = try await saving.saveAsPhrase(selection)

    #expect(result == .historyDisabled)
    #expect(!phrase.isFavorite)
    #expect(await saving.lastHistoryResult == .historyDisabled)
  }

  @Test func historyEntryDecodesLegacyPayloadWithV4Defaults() throws {
    let entry = HistoryEntry(
      id: UUID(uuidString: "00000000-0000-0000-0000-0000000000B0") ?? UUID(),
      text: "Legacy",
      language: .english,
      source: .text,
      createdAt: V4Fixtures.referenceDate
    )
    let data = try JSONEncoder().encode(entry)
    let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    var legacy = object
    legacy.removeValue(forKey: "inputText")
    legacy.removeValue(forKey: "modelMetadata")
    legacy.removeValue(forKey: "isUserAuthored")
    legacy.removeValue(forKey: "styleName")
    let legacyData = try JSONSerialization.data(withJSONObject: legacy)

    let decoded = try JSONDecoder().decode(HistoryEntry.self, from: legacyData)

    #expect(decoded == entry)
    #expect(decoded.modelMetadata == .notApplicable)
    #expect(!decoded.isUserAuthored)
    #expect(decoded.inputText == nil)
    #expect(decoded.styleName == nil)
  }

  @Test func historyEntryCodableRoundTripKeepsV4Fields() throws {
    let entry = HistoryEntry(
      id: UUID(uuidString: "00000000-0000-0000-0000-0000000000B1") ?? UUID(),
      text: "Expanded",
      language: .brazilianPortuguese,
      source: .text,
      createdAt: V4Fixtures.referenceDate,
      inputText: "Oi",
      modelMetadata: .localLLM(V4Fixtures.modelMetadata),
      isUserAuthored: true,
      styleName: "warm"
    )
    let data = try JSONEncoder().encode(entry)
    #expect(try JSONDecoder().decode(HistoryEntry.self, from: data) == entry)
  }
}
