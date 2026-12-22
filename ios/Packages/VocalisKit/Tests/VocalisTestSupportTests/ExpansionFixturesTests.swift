import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private struct ExpansionFixtureFile: Decodable {
  let version: Int
  let fragments: [ExpansionFragmentFixture]
  let llmScenarios: [ExpansionLLMScenarioFixture]
}

private struct GuardrailFixtureFile: Decodable {
  let version: Int
  let guardrails: [GuardrailFixture]
}

private func loadExpansionFixtureFile() throws -> ExpansionFixtureFile {
  let data = try loadRepositoryFixtureData("TestFixtures/expansion/expansion-fixtures.json")
  return try JSONDecoder().decode(ExpansionFixtureFile.self, from: data)
}

private func loadGuardrailFixtureFile() throws -> GuardrailFixtureFile {
  let data = try loadRepositoryFixtureData("TestFixtures/expansion/guardrail-fixtures.json")
  return try JSONDecoder().decode(GuardrailFixtureFile.self, from: data)
}

@Suite("Expansion fixtures (V4-T07)")
struct ExpansionFixturesTests {
  // MARK: Drift guard

  @Test func jsonMirrorsSwiftFragmentFixtures() throws {
    let file = try loadExpansionFixtureFile()

    #expect(file.version == 1)
    #expect(file.fragments == ExpansionFixtures.fragments)
    #expect(file.llmScenarios == ExpansionFixtures.llmScenarios)
  }

  @Test func jsonMirrorsSwiftGuardrailFixtures() throws {
    let file = try loadGuardrailFixtureFile()

    #expect(file.version == 1)
    #expect(file.guardrails == ExpansionFixtures.guardrails)
  }

  // MARK: Fragment coverage

  @Test func fragmentsCoverEnglishPortugueseAndEveryCategory() throws {
    let fragments = ExpansionFixtures.fragments

    #expect(Set(fragments.map(\.id)).count == fragments.count)
    // Doc 13 section 5: at least 100 items per language before V4 closes.
    #expect(fragments.filter { $0.language == .english }.count >= 100)
    #expect(fragments.filter { $0.language == .brazilianPortuguese }.count >= 100)
    #expect(Set(fragments.map(\.fragment)).count == fragments.count)
    let candidateIDs = fragments.flatMap(\.candidates).map(\.id)
    #expect(Set(candidateIDs).count == candidateIDs.count)
    #expect(Set(fragments.map(\.category)) == Set(ExpansionFragmentCategory.allCases))

    for fragment in fragments {
      #expect((1...ExpansionRequest.maximumCandidates).contains(fragment.maxCandidates))
      #expect(!fragment.fragment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      #expect(ExpansionFixtures.llmScenario(id: fragment.llmScenario) != nil)
      try ExpansionFixtures.request(for: fragment).validate()
    }
  }

  @Test func candidateFixturesMatchExpectationsAndValidate() throws {
    for fragment in ExpansionFixtures.fragments {
      #expect(fragment.candidates.count == fragment.expectation.candidateCount)
      #expect(!fragment.candidates.isEmpty)
      #expect(Set(fragment.candidates.map(\.id)).count == fragment.candidates.count)

      for fixture in fragment.candidates {
        let candidate = ExpansionFixtures.candidate(fixture)
        #expect(candidate.text == fixture.text)
        #expect(candidate.isUserAuthored == fixture.isUserAuthored)
        #expect(candidate.text.count <= fragment.expectation.maxCharacters)
        #expect(fixture.expectedVerdict.isAccepted)
        if fixture.isValid {
          try candidate.validate()
        }
      }
    }
  }

  @Test func candidatesPreserveExpectedEntities() {
    let negationMarkers = ["no", "not", "n't", "never", "sem", "não", "nunca"]

    for fragment in ExpansionFixtures.fragments {
      for fixture in fragment.candidates where fixture.isValid {
        let text = fixture.text.lowercased()
        for number in fragment.expectation.preservesNumbers {
          #expect(text.contains(number.lowercased()), "\(fixture.text) lost \(number)")
        }
        for noun in fragment.expectation.preservesProperNouns {
          #expect(text.contains(noun.lowercased()), "\(fixture.text) lost \(noun)")
        }
        if fragment.expectation.preservesNegation {
          #expect(
            negationMarkers.contains { text.contains($0) },
            "\(fixture.text) lost negation")
        }
      }
    }
  }

  // MARK: LLM scripts

  @Test func llmScenariosCoverEveryStateAndMapToFakeResponses() {
    let scenarios = ExpansionFixtures.llmScenarios

    #expect(Set(scenarios.map(\.id)).count == scenarios.count)
    #expect(Set(scenarios.map(\.scenario)) == Set(ExpansionLLMScenario.allCases))

    for scenario in scenarios {
      let response = ExpansionFixtures.llmResponse(for: scenario)
      switch scenario.scenario {
      case .valid, .empty, .malformed, .partial:
        #expect(response == .tokens(scenario.tokens))
      case .delayed:
        #expect(
          response
            == .delayedTokens(
              scenario.tokens,
              delay: .milliseconds(scenario.delayMilliseconds ?? 0)))
      case .timeout:
        #expect(response == scriptedResponse(scenario, endingWith: .timedOut))
      case .failure:
        #expect(response == scriptedResponse(scenario, endingWith: .generationFailed))
      case .cancel:
        #expect(response == .tokensThenHang(scenario.tokens))
      }
    }
  }

  @Test func llmScenarioFixturesDriveFakeLLM() async {
    for scenario in ExpansionFixtures.llmScenarios {
      let service = FakeLLMService(modelMetadata: ExpansionFixtures.modelMetadata)
      await service.enqueue(ExpansionFixtures.llmResponse(for: scenario))
      let stream = await service.stream(prompt: "Fixture prompt", config: LLMGenerationConfig())
      var iterator = stream.makeAsyncIterator()
      var events: [LLMStreamEvent] = []

      if scenario.scenario == .cancel {
        for _ in scenario.tokens {
          if let event = await iterator.next() {
            events.append(event)
          }
        }
        #expect(events.count == scenario.tokens.count)
        await service.cancel()
        if let terminal = await iterator.next() {
          events.append(terminal)
        }
        #expect(events.last == .failed(.cancelled))
      } else {
        while let event = await iterator.next() {
          events.append(event)
        }
      }

      let tokenCount = events.filter { event in
        if case .token = event {
          return true
        }
        return false
      }.count
      #expect(tokenCount == scenario.tokens.count)

      switch scenario.scenario {
      case .timeout:
        #expect(events.last == .failed(.timedOut))
      case .failure:
        #expect(events.last == .failed(.generationFailed))
      case .cancel:
        #expect(events.last == .failed(.cancelled))
      default:
        #expect(
          events.last
            == .completed(
              LLMCompletionMetadata(
                modelMetadata: ExpansionFixtures.modelMetadata,
                tokenCount: scenario.tokens.count,
                finishReason: .stop
              )))
      }
    }
  }

  // MARK: Guardrails

  @Test func guardrailFixturesCoverEveryRuleLanguageAndCategory() {
    let fixtures = ExpansionFixtures.guardrails

    #expect(Set(fixtures.map(\.id)).count == fixtures.count)
    #expect(Set(fixtures.map(\.candidate)).count == fixtures.count)
    #expect(Set(fixtures.map(\.category)) == Set(GuardrailFixtureCategory.allCases))
    #expect(
      Set(fixtures.flatMap(\.expectedViolations).map(\.rule)) == Set(GuardrailRule.allCases))
    #expect(fixtures.contains { $0.language == .english })
    #expect(fixtures.contains { $0.language == .brazilianPortuguese })

    for fixture in fixtures {
      #expect(ExpansionFixtures.verdict(for: fixture).isRejected == fixture.expectedRejected)
    }
  }

  @Test func fakeGuardrailPolicyReturnsFixtureVerdicts() {
    let policy = ExpansionFixtures.guardrailPolicy()

    for fixture in ExpansionFixtures.guardrails {
      let verdict = policy.validate(Candidate(text: fixture.candidate), input: fixture.input)
      #expect(verdict == ExpansionFixtures.verdict(for: fixture))
    }

    let userAuthored = Candidate(
      text: "You have a migraine. Take 500 mg.", isUserAuthored: true)
    #expect(policy.validate(userAuthored, input: "My head hurts") == .accepted)
  }

  // MARK: Expansion service

  @Test func expansionServicePlaysEveryFragmentFixture() async throws {
    for fragment in ExpansionFixtures.fragments {
      let service = FakeExpansionService(modelMetadata: ExpansionFixtures.modelMetadata)
      await service.enqueue(ExpansionFixtures.expansionResponse(for: fragment))
      let request = ExpansionFixtures.request(for: fragment)

      let result = try await service.expand(request)

      #expect(result.candidates.map(\.text) == fragment.candidates.map(\.text))
      #expect(result.isPartial == fragment.expectation.isPartial)
      #expect(result.modelMetadata == ExpansionFixtures.modelMetadata)
      #expect(await service.requests == [request])
    }
  }

  @Test func fragmentResultsAreDeterministicAcrossRuns() async throws {
    for fragment in ExpansionFixtures.fragments {
      let first = try await expandOnce(fragment)
      let second = try await expandOnce(fragment)
      #expect(first == second)
    }
  }
}

private func expandOnce(_ fragment: ExpansionFragmentFixture) async throws -> ExpansionResult {
  let service = FakeExpansionService(modelMetadata: ExpansionFixtures.modelMetadata)
  await service.enqueue(ExpansionFixtures.expansionResponse(for: fragment))
  return try await service.expand(ExpansionFixtures.request(for: fragment))
}

private func scriptedResponse(
  _ scenario: ExpansionLLMScenarioFixture,
  endingWith error: LLMError
) -> FakeLLMResponse {
  guard !scenario.tokens.isEmpty else {
    return .failure(error)
  }
  return .script(scenario.tokens.map(FakeLLMStreamStep.token) + [.failure(error)])
}
