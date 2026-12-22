import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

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

@Suite("V4 UI test expansion launch configuration (V4-T12)")
struct V4UITestConfigurationTests {
  @Test func keysAndTokensMatchPinnedUITestEnvironmentLiterals() {
    #expect(UITestExpansionConfiguration.scriptKey == "VOCALIS_UITEST_EXPANSION_SCRIPT")
    #expect(UITestExpansionConfiguration.modelKey == "VOCALIS_UITEST_EXPANSION_MODEL")
    #expect(UITestExpansionConfiguration.noModelValue == "none")
    let steps: [UITestExpansionConfiguration.Step] = [
      .fragment("en-everyday-water"), .empty, .timeout, .unavailable, .malformed,
      .generationFailure, .hang,
    ]
    #expect(
      steps.map(\.token) == [
        "en-everyday-water", "empty", "timeout", "unavailable", "malformed",
        "generation-failure", "hang",
      ])
    for step in steps {
      if case .fragment = step { continue }
      #expect(UITestExpansionConfiguration.Step(scenarioToken: step.token) == step)
    }
  }

  @Test func noEnvironmentKeepsFakeDefaults() {
    let configuration = UITestExpansionConfiguration(environment: [:])
    #expect(configuration.steps.isEmpty)
    #expect(configuration.scriptedResponses.isEmpty)
    #expect(configuration.includesModelMetadata)
    #expect(configuration.modelMetadata == ExpansionFixtures.modelMetadata)
  }

  @Test func scriptParsesFixtureIDsAndScenarioTokensInOrder() {
    let configuration = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey:
        " en-everyday-water , timeout,hang , unknown, en-partial-mixed ,, "
    ])
    #expect(
      configuration.steps == [
        .fragment("en-everyday-water"), .timeout, .hang, .fragment("en-partial-mixed"),
      ])
  }

  @Test func modelKeyNoneSuppressesMetadata() {
    let suppressed = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.modelKey: " none "
    ])
    #expect(!suppressed.includesModelMetadata)
    #expect(suppressed.modelMetadata == nil)

    let defaulted = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.modelKey: "qwen"
    ])
    #expect(defaulted.includesModelMetadata)
    #expect(defaulted.modelMetadata == ExpansionFixtures.modelMetadata)
  }

  @Test func scriptedResponsesMirrorFixtureExpectations() throws {
    let configuration = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey:
        "en-everyday-water,en-partial-mixed,empty,timeout,unavailable,malformed,generation-failure,hang"
    ])
    let responses = configuration.scriptedResponses
    #expect(responses.count == 8)

    let happy = try #require(ExpansionFixtures.fragment(id: "en-everyday-water"))
    #expect(responses[0] == .candidates(happy.candidates.map(ExpansionFixtures.candidate)))
    let partial = try #require(ExpansionFixtures.fragment(id: "en-partial-mixed"))
    #expect(responses[1] == .partial(partial.candidates.map(ExpansionFixtures.candidate)))
    #expect(responses[2] == .candidates([]))
    #expect(responses[3] == .failure(.timedOut))
    #expect(responses[4] == .failure(.modelUnavailable))
    #expect(responses[5] == .failure(.malformedOutput))
    #expect(responses[6] == .failure(.generationFailed))
    #expect(responses[7] == .hang)
  }

  @Test func scriptedServiceReturnsFixtureCandidatesWithMetadata() async throws {
    let configuration = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey: "en-everyday-water"
    ])
    let service = configuration.makeExpansionService()
    let fixture = try #require(ExpansionFixtures.fragment(id: "en-everyday-water"))
    let result = try await service.expand(ExpansionFixtures.request(for: fixture))

    #expect(result.candidates == fixture.candidates.map(ExpansionFixtures.candidate))
    #expect(result.modelMetadata == ExpansionFixtures.modelMetadata)
    #expect(!result.isPartial)
    #expect(await service.requests.count == 1)
  }

  @Test func scriptedServiceExposesPartialAndEmptyResults() async throws {
    let service = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey: "en-partial-mixed,empty"
    ]).makeExpansionService()
    let request = ExpansionRequest(fragment: "I need a taxi", language: .english)

    let partial = try await service.expand(request)
    #expect(partial.isPartial)
    #expect(partial.candidates.count == 1)

    let empty = try await service.expand(request)
    #expect(empty.candidates.isEmpty)
    #expect(!empty.isPartial)
  }

  @Test func scriptedServiceThrowsTypedFailures() async {
    let service = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey:
        "timeout,unavailable,malformed,generation-failure"
    ]).makeExpansionService()
    let request = ExpansionRequest(fragment: "I need water", language: .english)

    await expectExpansionError(.timedOut) { try await service.expand(request) }
    await expectExpansionError(.modelUnavailable) { try await service.expand(request) }
    await expectExpansionError(.malformedOutput) { try await service.expand(request) }
    await expectExpansionError(.generationFailed) { try await service.expand(request) }
  }

  @Test func scriptedHangEndsAsCancelledWhenCancelled() async {
    let service = UITestExpansionConfiguration(environment: [
      UITestExpansionConfiguration.scriptKey: "hang"
    ]).makeExpansionService()
    let request = ExpansionRequest(fragment: "I need water", language: .english)

    let call = Task {
      await expectExpansionError(.cancelled) { try await service.expand(request) }
    }
    var requests: [ExpansionRequest] = []
    while requests.isEmpty {
      requests = await service.requests
      await Task.yield()
    }
    await service.cancel()
    await call.value
    #expect(await service.cancelCount == 1)
  }
}
