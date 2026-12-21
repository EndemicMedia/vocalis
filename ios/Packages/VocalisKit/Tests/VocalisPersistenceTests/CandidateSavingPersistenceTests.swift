import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("SwiftDataRepository candidate saving")
struct CandidateSavingPersistenceTests {
  @Test func recordInHistoryPersistsSelectionAndContentFreeAudit() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let metadata = makeLLMModelMetadata()
    let verdict = GuardrailVerdict(
      violations: [
        GuardrailViolation(rule: .numberAdded, severity: .warning),
        GuardrailViolation(rule: .factAdded, severity: .error),
      ])
    let candidate = makeCandidate(
      text: "Expanded text",
      modelMetadata: metadata,
      isEdited: true,
      isUserAuthored: true,
      rank: 1,
      guardrailStatus: verdict
    )
    let selection = makeSelection(
      candidate: candidate,
      inputText: "fragmento",
      language: .brazilianPortuguese,
      styleName: "Formal"
    )

    let result = try await repository.recordInHistory(selection)
    let entry = try #require(result.entry)
    #expect(entry.text == candidate.text)
    #expect(entry.language == selection.language)
    #expect(entry.source == .text)
    #expect(entry.createdAt == selection.spokenAt)
    #expect(entry.inputText == selection.inputText)
    #expect(entry.modelMetadata == .localLLM(metadata))
    #expect(entry.isUserAuthored)
    #expect(entry.styleName == selection.styleName)
    #expect(try await repository.allHistoryEntries() == [entry])

    let activities = try await repository.expansionActivities()
    #expect(activities.count == 1)
    let activity = try #require(activities.first)
    #expect(activity.historyEntryID == entry.id)
    #expect(activity.modelMetadata == metadata)
    #expect(activity.outcome == .recorded)
    #expect(activity.candidateRank == 1)
    #expect(activity.isEdited)
    #expect(activity.guardrailSummary?.severity == .error)
    #expect(activity.guardrailSummary?.rules == [.numberAdded, .factAdded])

    // The audit row never carries candidate or fragment text.
    let encoded = try JSONEncoder().encode(activity)
    let json = try #require(String(data: encoded, encoding: .utf8))
    #expect(!json.contains(candidate.text))
    #expect(!json.contains(selection.inputText))
  }

  @Test func recordInHistoryWritesNothingWhenHistoryIsOff() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    _ = try await repository.setHistoryEnabled(false)
    let savesBefore = probe.saveCount

    let result = try await repository.recordInHistory(makeSelection())
    #expect(result == .historyDisabled)
    #expect(probe.saveCount == savesBefore)
    #expect(try storedHistoryCount(in: container) == 0)
    #expect(try await repository.expansionActivities().isEmpty)
  }

  @Test func saveAsPhraseStoresVerbatimCandidateWithSourceAndFavorite() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let text = "  Texto salvo, exatamente.  "
    let selection = makeSelection(
      candidate: makeCandidate(text: text),
      language: .brazilianPortuguese
    )

    let phrase = try await repository.saveAsPhrase(selection, isFavorite: true)
    #expect(phrase.text == text)
    #expect(phrase.language == .brazilianPortuguese)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.isFavorite)
    #expect(try await repository.allPhrases() == [phrase])
    #expect(try await repository.allHistoryEntries().isEmpty)
  }

  @Test func invalidSelectionWritesNothing() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let invalid = makeSelection(candidate: makeCandidate(text: " \n "))

    await expectError(.emptyText) {
      try await repository.recordInHistory(invalid)
    }
    await expectError(.emptyText) {
      try await repository.saveAsPhrase(invalid, isFavorite: false)
    }
    #expect(probe.saveCount == 0)
    #expect(try storedHistoryCount(in: container) == 0)
    #expect(try storedPhraseCount(in: container) == 0)
    #expect(try await repository.expansionActivities().isEmpty)
  }

  @Test func failedSaveRollsBackHistoryAndAuditTogether() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    probe.failSaves(true)

    await expectError(.storageFailure) {
      try await repository.recordInHistory(makeSelection())
    }
    #expect(try storedHistoryCount(in: container) == 0)
    #expect(try await repository.expansionActivities().isEmpty)

    probe.failSaves(false)
    let result = try await repository.recordInHistory(makeSelection())
    #expect(result.entry != nil)
    #expect(try storedHistoryCount(in: container) == 1)
    #expect(try await repository.expansionActivities().count == 1)
  }

  @Test func fakeLLMFlowPersistsAFullCandidateRecord() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let metadata = makeLLMModelMetadata()
    let llm = FakeLLMService()
    try await llm.load(LLMModelDescriptor(metadata: metadata))
    await llm.enqueue(.tokens(["Expanded ", "by the fake."]))
    let stream = await llm.stream(prompt: "Expand: hello", config: LLMGenerationConfig())
    var generated = ""
    for await event in stream {
      if case .token(let token) = event {
        generated += token.text
      }
    }
    #expect(generated == "Expanded by the fake.")

    let selection = makeSelection(
      candidate: makeCandidate(text: generated).ranked(1, score: 0.9),
      inputText: "hello"
    )
    let entry = try #require(try await repository.recordInHistory(selection).entry)
    #expect(entry.text == generated)
    #expect(entry.modelMetadata == .localLLM(metadata))
    let phrase = try await repository.saveAsPhrase(selection, isFavorite: true)
    #expect(phrase.text == generated)
    #expect(try await repository.allHistoryEntries() == [entry])
    let activity = try #require(try await repository.expansionActivities().first)
    #expect(activity.modelMetadata == metadata)
    #expect(activity.candidateRank == 1)
  }

  @Test func editedTextIsNeverSilentlyAltered() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let userText = "  Minha própria redação, sem alterações.  "
    let selection = makeSelection(
      candidate: makeCandidate(text: userText).edited(to: userText),
      language: .brazilianPortuguese
    )

    let entry = try #require(try await repository.recordInHistory(selection).entry)
    #expect(entry.text == userText)
    #expect(entry.isUserAuthored)
    let phrase = try await repository.saveAsPhrase(selection, isFavorite: false)
    #expect(phrase.text == userText)
  }
}
