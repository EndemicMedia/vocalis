import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("V4 history persistence")
struct V4HistoryPersistenceTests {
  @Test func v4FieldsRoundTripThroughTheRepository() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let metadata = makeLLMModelMetadata()
    let draft = HistoryDraft(
      text: "Expanded text",
      language: .brazilianPortuguese,
      source: .text,
      spokenAt: LocalDataFixtures.referenceDate,
      inputText: "fragmento curto",
      modelMetadata: .localLLM(metadata),
      isUserAuthored: true,
      styleName: "Friendly"
    )

    let result = try await repository.appendHistoryEntry(draft)
    let entry = try #require(result.entry)
    #expect(entry.text == draft.text)
    #expect(entry.language == draft.language)
    #expect(entry.source == draft.source)
    #expect(entry.createdAt == draft.spokenAt)
    #expect(entry.inputText == draft.inputText)
    #expect(entry.modelMetadata == .localLLM(metadata))
    #expect(entry.isUserAuthored)
    #expect(entry.styleName == draft.styleName)

    let stored = try await repository.allHistoryEntries()
    #expect(stored == [entry])
    #expect(try storedHistoryEntries(in: container) == [entry])
  }

  @Test func v4FieldsSurviveRelaunchInTheFileStore() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)
    let metadata = makeLLMModelMetadata()
    let entry = HistoryEntry(
      id: LocalDataFixtures.fixtureID(11),
      text: "Kept across launch",
      language: .english,
      source: .text,
      createdAt: LocalDataFixtures.referenceDate,
      inputText: "kept input",
      modelMetadata: .localLLM(metadata),
      isUserAuthored: true,
      styleName: "Formal"
    )

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = makeRepository(container: firstContainer)
    _ = try await firstRepository.appendHistoryEntry(
      HistoryDraft(
        text: entry.text,
        language: entry.language,
        source: entry.source,
        spokenAt: entry.createdAt,
        inputText: entry.inputText,
        modelMetadata: entry.modelMetadata,
        isUserAuthored: entry.isUserAuthored,
        styleName: entry.styleName
      ))

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = makeRepository(container: secondContainer)
    let reopened = try await secondRepository.allHistoryEntries()
    #expect(reopened.count == 1)
    #expect(reopened.first?.inputText == entry.inputText)
    #expect(reopened.first?.modelMetadata == entry.modelMetadata)
    #expect(reopened.first?.isUserAuthored == true)
    #expect(reopened.first?.styleName == entry.styleName)
  }

  @Test func editedCandidateIsPersistedUserAuthoredAndVerbatim() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let editedText = "  Texto editado pelo usuário.  "
    let edited = makeCandidate().edited(to: editedText)
    #expect(edited.isEdited)
    #expect(edited.isUserAuthored)
    #expect(edited.guardrailStatus == nil)

    let result = try await repository.appendHistoryEntry(
      HistoryDraft(
        text: edited.text,
        language: .brazilianPortuguese,
        source: .text,
        inputText: "texto original",
        modelMetadata: edited.modelMetadata.map(UtteranceModelMetadata.localLLM) ?? .notApplicable,
        isUserAuthored: edited.isUserAuthored
      ))
    let entry = try #require(result.entry)
    #expect(entry.text == editedText)
    #expect(entry.isUserAuthored)
  }

  @Test func entriesStayOrderedByTimeWithV4Fields() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let earlier = LocalDataFixtures.referenceDate
    let later = earlier.addingTimeInterval(60)
    let olderMetadata = LLMModelMetadata(id: "older", displayName: "Older", version: "1")
    let newerMetadata = LLMModelMetadata(id: "newer", displayName: "Newer", version: "2")

    let newer = try #require(
      try await repository.appendHistoryEntry(
        HistoryDraft(
          text: "Newer",
          language: .english,
          source: .text,
          spokenAt: later,
          modelMetadata: .localLLM(newerMetadata)
        )
      ).entry
    )
    let older = try #require(
      try await repository.appendHistoryEntry(
        HistoryDraft(
          text: "Older",
          language: .english,
          source: .text,
          spokenAt: earlier,
          modelMetadata: .localLLM(olderMetadata)
        )
      ).entry
    )

    #expect(try await repository.allHistoryEntries() == [newer, older])
  }

  @Test func failedSaveLeavesNoPartialV4HistoryRowAcrossRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)
    let probe = TestStoreProbe()
    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let repository = makeRepository(container: container, probe: probe)
    let draft = HistoryDraft(
      text: "Never written",
      language: .english,
      source: .text,
      inputText: "fragment",
      modelMetadata: .localLLM(makeLLMModelMetadata()),
      isUserAuthored: true,
      styleName: "Concise"
    )
    probe.failSaves(true)

    await expectError(.storageFailure) {
      try await repository.appendHistoryEntry(draft)
    }
    #expect(try storedHistoryCount(in: container) == 0)

    // A relaunch after the failed write sees no partial row.
    let reopened = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let reopenedRepository = makeRepository(container: reopened)
    #expect(try await reopenedRepository.allHistoryEntries().isEmpty)

    let result = try await reopenedRepository.appendHistoryEntry(draft)
    #expect(result.entry?.inputText == "fragment")
    #expect(result.entry?.isUserAuthored == true)
    #expect(try storedHistoryCount(in: reopened) == 1)
  }
}
