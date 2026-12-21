import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("Expansion activity and feedback persistence")
struct ExpansionActivityPersistenceTests {
  @Test func activityRoundTripKeepsMetadataAndNeverStoresText() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let selection = makeSelection(
      candidate: makeCandidate(
        text: "Candidate secret text",
        isEdited: true,
        rank: 3,
        guardrailStatus: GuardrailVerdict(
          violations: [
            GuardrailViolation(rule: .unsafeContent, severity: .blocking)
          ])
      ),
      inputText: "Fragment secret text"
    )
    let activity = ExpansionActivity(
      occurredAt: LocalDataFixtures.referenceDate,
      selection: selection,
      outcome: .failed,
      failureCode: LLMError.timedOut.code
    )

    let recorded = try await repository.recordExpansionActivity(activity)
    #expect(recorded == activity)
    let stored = try await repository.expansionActivities()
    #expect(stored == [activity])
    let model = try #require(stored.first?.modelMetadata)
    #expect(model == makeLLMModelMetadata())
    #expect(stored.first?.candidateRank == 3)
    #expect(stored.first?.isEdited == true)
    #expect(stored.first?.failureCode == "timed-out")
    #expect(stored.first?.guardrailSummary?.severity == .blocking)
    #expect(stored.first?.guardrailSummary?.rules == [.unsafeContent])

    let encoded = try JSONEncoder().encode(try #require(stored.first))
    let json = try #require(String(data: encoded, encoding: .utf8))
    #expect(!json.contains("Candidate secret text"))
    #expect(!json.contains("Fragment secret text"))
  }

  @Test func activitiesAreListedNewestFirst() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let earlier = ExpansionActivity(
      occurredAt: LocalDataFixtures.referenceDate,
      outcome: .recorded
    )
    let later = ExpansionActivity(
      occurredAt: LocalDataFixtures.referenceDate.addingTimeInterval(30),
      outcome: .failed,
      failureCode: LLMError.generationFailed.code
    )

    _ = try await repository.recordExpansionActivity(earlier)
    _ = try await repository.recordExpansionActivity(later)
    #expect(try await repository.expansionActivities() == [later, earlier])
    #expect(try await repository.expansionActivity(id: earlier.id) == earlier)
  }

  @Test func feedbackRoundTrip() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let historyID = LocalDataFixtures.fixtureID(21)
    let phraseID = LocalDataFixtures.fixtureID(22)
    let earlier = CandidateFeedback(
      createdAt: LocalDataFixtures.referenceDate,
      historyEntryID: historyID,
      rating: .helpful
    )
    let later = CandidateFeedback(
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(10),
      phraseID: phraseID,
      rating: .notHelpful,
      reasonCode: "meaning-changed"
    )

    _ = try await repository.recordCandidateFeedback(earlier)
    _ = try await repository.recordCandidateFeedback(later)
    let stored = try await repository.candidateFeedback()
    #expect(stored == [later, earlier])
    #expect(stored.first?.phraseID == phraseID)
    #expect(stored.last?.historyEntryID == historyID)
  }

  @Test func damagedActivityRowReadsAsMissingInsteadOfADefault() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = ModelContext(container)
    let record = VocalisSchemaV2.ExpansionActivityRecord(
      activity: ExpansionActivity(
        occurredAt: LocalDataFixtures.referenceDate,
        outcome: .recorded
      ))
    record.outcomeRaw = "not an outcome"
    context.insert(record)
    try context.save()

    let repository = makeRepository(container: container)
    #expect(try await repository.expansionActivities().isEmpty)
  }

  @Test func failedActivitySaveWritesNothing() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    probe.failSaves(true)

    await expectError(.storageFailure) {
      try await repository.recordExpansionActivity(
        ExpansionActivity(
          occurredAt: LocalDataFixtures.referenceDate,
          outcome: .recorded
        ))
    }
    #expect(try await repository.expansionActivities().isEmpty)
  }
}
