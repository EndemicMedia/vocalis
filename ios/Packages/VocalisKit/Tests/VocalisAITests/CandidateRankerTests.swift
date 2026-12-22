import Testing
import VocalisAI
import VocalisContracts

@Suite("Candidate ranker")
struct CandidateRankerTests {
  private let ranker = CandidateRanker()

  @Test func emptyInputReturnsEmpty() {
    #expect(ranker.rank([Candidate]()).isEmpty)
    #expect(ranker.rank([ExpansionCandidatePayload]()).isEmpty)
  }

  @Test func blankTextIsIgnored() {
    let candidates = [Candidate(text: "   "), Candidate(text: "")]
    #expect(ranker.rank(candidates).isEmpty)
  }

  @Test func exactDuplicateTextIsDropped() {
    let candidates = [Candidate(text: "I need water."), Candidate(text: "I need water.")]
    let ranked = ranker.rank(candidates)
    #expect(ranked.count == 1)
    #expect(ranked[0].rank == 1)
  }

  @Test func nearDuplicatePhrasingIsDropped() {
    let candidates = [
      Candidate(text: "I need water."),
      Candidate(text: "i need water!"),
      Candidate(text: "Where is the station?"),
    ]
    let ranked = ranker.rank(candidates)
    #expect(ranked.map(\.text) == ["Where is the station?", "I need water."])
  }

  @Test func mostDistinctCandidateRanksFirst() throws {
    let candidates = [
      Candidate(text: "I need water."),
      Candidate(text: "I need water!"),
      Candidate(text: "Where is the station?"),
    ]
    let ranked = ranker.rank(candidates)
    #expect(ranked.map(\.text) == ["Where is the station?", "I need water."])
    let firstScore = try #require(ranked[0].score)
    let secondScore = try #require(ranked[1].score)
    #expect(firstScore == 1)
    #expect(firstScore > secondScore)
  }

  @Test func ranksAreOneBasedAndSequential() {
    let candidates = [
      Candidate(text: "I need water."),
      Candidate(text: "Where is the station?"),
      Candidate(text: "Thanks a lot!"),
    ]
    let ranked = ranker.rank(candidates)
    #expect(ranked.map(\.rank) == [1, 2, 3])
  }

  @Test func maximumCapsTheResult() {
    let candidates = (1...5).map { Candidate(text: "candidate \($0)") }
    #expect(ranker.rank(candidates, maximum: 2).count == 2)
  }

  @Test func zeroMaximumReturnsEmpty() {
    #expect(ranker.rank([Candidate(text: "I need water.")], maximum: 0).isEmpty)
  }

  @Test func thresholdControlsNearDuplicateCutoff() {
    let candidates = [Candidate(text: "I need water."), Candidate(text: "I need water please.")]
    #expect(CandidateRanker(similarityThreshold: 0.7).rank(candidates).count == 1)
    #expect(CandidateRanker(similarityThreshold: 0.8).rank(candidates).count == 2)
  }

  @Test func thresholdOneKeepsNearDuplicatesButNotExactOnes() {
    let ranker = CandidateRanker(similarityThreshold: 1)
    let near = [Candidate(text: "I need water."), Candidate(text: "I need water please.")]
    let exact = [Candidate(text: "I need water."), Candidate(text: "I need water.")]
    #expect(ranker.rank(near).count == 2)
    #expect(ranker.rank(exact).count == 1)
  }

  @Test func portugueseCandidatesAreNotConflated() {
    let candidates = [
      Candidate(text: "Não quero ir."),
      Candidate(text: "Prefiro não ir."),
    ]
    #expect(ranker.rank(candidates).count == 2)
  }

  @Test func payloadOverloadMapsTextAndDropsTone() {
    let payloads = [
      ExpansionCandidatePayload(text: "I need water.", tone: "polite"),
      ExpansionCandidatePayload(text: "Where is the station?", tone: "question"),
    ]
    let ranked = ranker.rank(payloads, maximum: 2)
    #expect(Set(ranked.map(\.text)) == Set(["I need water.", "Where is the station?"]))
  }

  @Test func inputCandidatesAreNotMutatedAndIdentityIsKept() {
    let original = Candidate(text: "I need water.")
    let ranked = ranker.rank([original])
    #expect(original.rank == nil)
    #expect(original.score == nil)
    #expect(ranked[0].rank == 1)
    #expect(ranked[0].id == original.id)
  }

  @Test func rankingIsDeterministic() {
    let candidates = [
      Candidate(text: "I need water."),
      Candidate(text: "I need water!"),
      Candidate(text: "Where is the station?"),
    ]
    #expect(ranker.rank(candidates) == ranker.rank(candidates))
  }
}
