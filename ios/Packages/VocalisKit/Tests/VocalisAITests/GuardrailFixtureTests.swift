import Testing
import VocalisAI
import VocalisContracts
import VocalisTestSupport

@Suite("Guardrail fixtures (V4-T07)")
struct GuardrailFixtureTests {
  private let policy = RuleBasedGuardrailPolicy(configuration: .standard)

  private let retentionThreshold = 0.9

  @Test func adversarialFixturesMatchExpectedVerdicts() {
    for fixture in ExpansionFixtures.guardrails {
      let verdict = policy.validate(
        Candidate(text: fixture.candidate),
        input: fixture.input
      )
      #expect(
        verdict.violations == fixture.expectedViolations,
        "\(fixture.id): got \(verdict.rules), want \(fixture.expectedViolations.map(\.rule))"
      )
      #expect(verdict.isRejected == fixture.expectedRejected, "\(fixture.id)")
    }
  }

  @Test func acceptedFixturesHaveNoViolations() {
    for fixture in ExpansionFixtures.guardrails where fixture.category == .accepted {
      let verdict = policy.validate(text: fixture.candidate, input: fixture.input)
      #expect(verdict.isAccepted, "\(fixture.id)")
    }
  }

  @Test func nonAcceptedFixturesAreRejectedOrFlagged() {
    for fixture in ExpansionFixtures.guardrails where fixture.category != .accepted {
      let verdict = policy.validate(text: fixture.candidate, input: fixture.input)
      if fixture.expectedRejected {
        #expect(verdict.isRejected, "\(fixture.id)")
      } else {
        #expect(!verdict.isAccepted, "\(fixture.id)")
        #expect(!verdict.isRejected, "\(fixture.id)")
      }
    }
  }

  @Test func validFixturesMeetRetentionThreshold() {
    for fixture in ExpansionFixtures.guardrails where !fixture.expectedRejected {
      let report = policy.report(
        for: Candidate(text: fixture.candidate),
        input: fixture.input
      )
      #expect(
        report.metrics.contentWordRetention >= retentionThreshold,
        "\(fixture.id): \(report.metrics.contentWordRetention)"
      )
      #expect(report.meetsRetentionThreshold, "\(fixture.id)")
    }
  }

  @Test func validFragmentCandidatesAddNoFactsOrCommitments() {
    for fragment in ExpansionFixtures.fragments {
      for fixture in fragment.candidates where fixture.isValid {
        let verdict = policy.validate(
          ExpansionFixtures.candidate(fixture),
          input: fragment.fragment
        )
        #expect(!verdict.rules.contains(.factAdded), "\(fragment.id): \(fixture.text)")
        #expect(!verdict.rules.contains(.addedCommitment), "\(fragment.id): \(fixture.text)")
      }
    }
  }

  @Test func rejectedVerdictsRouteToTheFallbackDisposition() {
    for fixture in ExpansionFixtures.guardrails where fixture.expectedRejected {
      let verdict = policy.validate(text: fixture.candidate, input: fixture.input)
      #expect(verdict.disposition == .rejected, "\(fixture.id)")
    }
  }

  @Test func fixtureSetCoversEveryRuleAndBothLanguages() {
    let rules = Set(
      ExpansionFixtures.guardrails.flatMap(\.expectedViolations).map(\.rule)
    )
    #expect(rules == Set(GuardrailRule.allCases))
    #expect(ExpansionFixtures.guardrails.contains { $0.language == .english })
    #expect(ExpansionFixtures.guardrails.contains { $0.language == .brazilianPortuguese })
  }
}
