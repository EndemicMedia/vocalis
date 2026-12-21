import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Asserts `operation` throws `expected` and records an issue otherwise.
private func expectExpansionError<T>(
  _ expected: ExpansionError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as ExpansionError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

@Suite("Expansion request values")
struct ExpansionRequestTests {
  @Test func defaultRequestAsksForThreeCandidates() {
    let request = ExpansionRequest(fragment: "Oi", language: .brazilianPortuguese)
    #expect(request.maxCandidates == 3)
    #expect(request.style == nil)
    #expect(request.context == nil)
    #expect(ExpansionRequest.maximumCandidates == 3)
    #expect(throws: Never.self) {
      try request.validate()
    }
  }

  @Test func validateAcceptsCandidateBounds() throws {
    try ExpansionRequest(fragment: "Oi", language: .english, maxCandidates: 1).validate()
    try ExpansionRequest(fragment: "Oi", language: .english, maxCandidates: 3).validate()
  }

  @Test func emptyFragmentIsANoOpError() {
    #expect(throws: ExpansionError.emptyInput) {
      try ExpansionRequest(fragment: " \n", language: .english).validate()
    }
  }

  @Test func longFragmentIsRejected() {
    let request = ExpansionRequest(
      fragment: String(repeating: "a", count: 1_001), language: .english)
    #expect(throws: ExpansionError.inputTooLong(limit: 1_000)) {
      try request.validate()
    }
  }

  @Test(arguments: [0, -1, 4, 10])
  func candidateCountOutsideRangeIsRejected(count: Int) {
    let request = ExpansionRequest(fragment: "Oi", language: .english, maxCandidates: count)
    #expect(throws: ExpansionError.invalidConfiguration) {
      try request.validate()
    }
  }

  @Test func styleAndContextArePlainValues() {
    let style = ExpansionStyle(name: "concise", summary: "Short, warm, no emoji.")
    let context = ExpansionContext(
      presetName: "clinic",
      presetContext: "At a clinic appointment.",
      phraseBankMatches: ["Water, please."],
      customVocabulary: ["Vocalis"],
      previousTurns: ["Hello."]
    )
    let request = ExpansionRequest(
      fragment: "Água", language: .brazilianPortuguese, style: style, context: context)
    #expect(request.style == style)
    #expect(request.context?.presetName == "clinic")
    #expect(request.context?.phraseBankMatches == ["Water, please."])
    #expect(request.context?.customVocabulary == ["Vocalis"])
    #expect(request.context?.previousTurns == ["Hello."])
  }

  @Test func resultReportsEmptinessAndMetadata() {
    let candidate = V4Fixtures.candidate()
    let result = ExpansionResult(
      candidates: [candidate], modelMetadata: V4Fixtures.modelMetadata, isPartial: true)
    #expect(!result.isEmpty)
    #expect(result.candidates == [candidate])
    #expect(result.isPartial)
    #expect(result.modelMetadata == V4Fixtures.modelMetadata)
    #expect(ExpansionResult(candidates: []).isEmpty)
  }

  @Test func errorCodesAreStableUniqueAndContentFree() {
    let errors: [(ExpansionError, String)] = [
      (.emptyInput, "empty-input"),
      (.inputTooLong(limit: 1_000), "input-too-long"),
      (.invalidConfiguration, "invalid-configuration"),
      (.cancelled, "cancelled"),
      (.timedOut, "timed-out"),
      (.modelUnavailable, "model-unavailable"),
      (.generationFailed, "generation-failed"),
      (.malformedOutput, "malformed-output"),
      (.noCandidates, "no-candidates"),
      (.guardrailRejected, "guardrail-rejected"),
    ]
    for (error, code) in errors {
      #expect(error.code == code)
    }
    #expect(Set(errors.map(\.1)).count == errors.count)
  }
}

@Suite("ExpansionService contract and fake")
struct ExpansionServiceContractTests {
  @Test func expandReturnsScriptedCandidatesWithMetadata() async throws {
    let service = FakeExpansionService(modelMetadata: V4Fixtures.modelMetadata)
    let first = V4Fixtures.candidate(text: "First")
    let second = V4Fixtures.candidate(text: "Second")
    await service.enqueue(.candidates([first, second]))
    let request = ExpansionRequest(fragment: "Oi", language: .brazilianPortuguese)

    let result = try await service.expand(request)

    #expect(result.candidates == [first, second])
    #expect(result.modelMetadata == V4Fixtures.modelMetadata)
    #expect(!result.isPartial)
    #expect(await service.requests == [request])
  }

  @Test func partialResultIsMarked() async throws {
    let service = FakeExpansionService()
    await service.enqueue(.partial([V4Fixtures.candidate()]))
    let result = try await service.expand(
      ExpansionRequest(fragment: "Oi", language: .english))
    #expect(result.isPartial)
    #expect(result.candidates.count == 1)
  }

  @Test func scriptedFailuresAreTypedAndConsumedInOrder() async {
    let service = FakeExpansionService()
    await service.enqueue([.failure(.malformedOutput), .failure(.timedOut)])
    let request = ExpansionRequest(fragment: "Oi", language: .english)
    await expectExpansionError(.malformedOutput) {
      try await service.expand(request)
    }
    await expectExpansionError(.timedOut) {
      try await service.expand(request)
    }
  }

  @Test func invalidRequestNeverReachesTheFakeQueue() async throws {
    let service = FakeExpansionService()
    await service.enqueue(.candidates([V4Fixtures.candidate()]))
    await expectExpansionError(.emptyInput) {
      try await service.expand(ExpansionRequest(fragment: "  ", language: .english))
    }
    #expect(await service.requests.isEmpty)
    let result = try await service.expand(
      ExpansionRequest(fragment: "Oi", language: .english))
    #expect(result.candidates.count == 1)
  }

  @Test func cancelEndsHungExpansionWithCancelled() async {
    let service = FakeExpansionService()
    await service.enqueue(.hang)
    let request = ExpansionRequest(fragment: "Oi", language: .english)
    let call = Task {
      try await service.expand(request)
    }

    var spins = 0
    while await service.requests.isEmpty && spins < 1_000 {
      spins += 1
      await Task.yield()
    }
    #expect(await service.requests.count == 1)
    await service.cancel()

    do {
      _ = try await call.value
      Issue.record("expected cancellation")
    } catch let error as ExpansionError {
      #expect(error == .cancelled)
    } catch {
      Issue.record("expected ExpansionError.cancelled, got \(error)")
    }
    #expect(await service.cancelCount == 1)
  }

  @Test func resetClearsScriptsAndLogs() async throws {
    let service = FakeExpansionService(modelMetadata: V4Fixtures.modelMetadata)
    _ = try await service.expand(ExpansionRequest(fragment: "Oi", language: .english))
    await service.cancel()

    await service.reset()
    #expect(await service.requests.isEmpty)
    #expect(await service.cancelCount == 0)
    #expect(await service.modelMetadata == nil)
  }
}
