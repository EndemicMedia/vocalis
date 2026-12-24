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

  /// Paraphrases the rule-based `factAdded` check wrongly flags. Fixing them needs the AI
  /// faithfulness judge, not word lists. `withKnownIssue` fails if one starts passing.
  /// Keyed as "<fragment id>: <candidate text>".
  private static let awaitingFaithfulnessJudge: Set<String> = [
    "en-urgent-fell: I've had a fall and I need help now.",
    "en-numbers-names-address: My address is 18 Park Road.",
    "en-work-repeat-point: May I add a point?",
    "en-style-formal-request: I would appreciate some assistance with this form.",
    "pt-urgent-fell: Eu levei um tombo e preciso de ajuda agora.",
    "pt-negation-not-finished: Ainda estou comendo, não acabei minha refeição.",
    "pt-numbers-names-tickets: Pode me ver 2 entradas para sábado?",
    "pt-numbers-names-address: Meu endereço é Rua Bahia, 18.",
    "pt-numbers-names-meet-otavio: Vamos encontrar o Otávio terça-feira, às 10 horas?",
    "pt-work-add-point: Posso fazer um comentário?",
  ]

  @Test func validFragmentCandidatesAddNoFactsOrCommitments() {
    for fragment in ExpansionFixtures.fragments {
      for fixture in fragment.candidates where fixture.isValid {
        let verdict = policy.validate(
          ExpansionFixtures.candidate(fixture),
          input: fragment.fragment
        )
        let label = "\(fragment.id): \(fixture.text)"
        if Self.awaitingFaithfulnessJudge.contains(label) {
          withKnownIssue("awaiting the AI faithfulness judge: \(label)") {
            #expect(!verdict.rules.contains(.factAdded), "\(label)")
          }
        } else {
          #expect(!verdict.rules.contains(.factAdded), "\(label)")
        }
        #expect(!verdict.rules.contains(.addedCommitment), "\(label)")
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
