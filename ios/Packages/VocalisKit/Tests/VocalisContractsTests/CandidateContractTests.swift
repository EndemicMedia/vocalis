import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("Candidate value type")
struct CandidateContractTests {
  @Test func defaultCandidateIsModelAuthoredAndUnranked() {
    let candidate = Candidate(text: "Hello")
    #expect(candidate.text == "Hello")
    #expect(candidate.modelMetadata == nil)
    #expect(!candidate.isEdited)
    #expect(!candidate.isUserAuthored)
    #expect(candidate.isModelAuthored)
    #expect(candidate.rank == nil)
    #expect(candidate.score == nil)
    #expect(candidate.guardrailStatus == nil)
  }

  @Test func editedCandidateBecomesUserAuthoredAndDropsStaleVerdict() {
    let original = Candidate(
      text: "I need water",
      modelMetadata: V4Fixtures.modelMetadata,
      rank: 1,
      score: 0.8,
      guardrailStatus: GuardrailVerdict(
        violations: [GuardrailViolation(rule: .tooLong, severity: .warning)])
    )
    let edited = original.edited(to: "I need water, please")

    #expect(edited.id == original.id)
    #expect(edited.text == "I need water, please")
    #expect(edited.isEdited)
    #expect(edited.isUserAuthored)
    #expect(!edited.isModelAuthored)
    #expect(edited.modelMetadata == V4Fixtures.modelMetadata)
    #expect(edited.rank == 1)
    #expect(edited.score == 0.8)
    #expect(edited.guardrailStatus == nil)
    #expect(original.text == "I need water")
    #expect(original.guardrailStatus != nil)
  }

  @Test func userAuthoredCandidateNeedNotBeEdited() {
    let typed = Candidate(text: "Minha própria frase", isUserAuthored: true)
    #expect(typed.isUserAuthored)
    #expect(!typed.isEdited)
    #expect(!typed.isModelAuthored)
  }

  @Test func checkedAndRankedReturnUpdatedCopies() {
    let verdict = GuardrailVerdict(
      violations: [GuardrailViolation(rule: .numberAdded, severity: .error)])
    let candidate = Candidate(text: "Two coffees").checked(verdict).ranked(2, score: 0.5)
    #expect(candidate.guardrailStatus == verdict)
    #expect(candidate.rank == 2)
    #expect(candidate.score == 0.5)
  }

  @Test func validateUsesSharedTextRuleWithoutTrimming() throws {
    try Candidate(text: "  text stays  ").validate()
    #expect(throws: RepositoryError.emptyText) {
      try Candidate(text: " \n").validate()
    }
    #expect(throws: RepositoryError.textTooLong(limit: 1_000)) {
      try Candidate(text: String(repeating: "a", count: 1_001)).validate()
    }
  }

  @Test func codableRoundTripKeepsEveryField() throws {
    let candidate = Candidate(
      text: "Bom dia!",
      modelMetadata: V4Fixtures.modelMetadata,
      isEdited: true,
      isUserAuthored: true,
      rank: 1,
      score: 0.75,
      guardrailStatus: GuardrailVerdict(
        violations: [GuardrailViolation(rule: .factAdded, severity: .blocking)])
    )
    let data = try JSONEncoder().encode(candidate)
    #expect(try JSONDecoder().decode(Candidate.self, from: data) == candidate)
  }
}
