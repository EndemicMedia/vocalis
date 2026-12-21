import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("Guardrail policy contract")
struct GuardrailPolicyContractTests {
  @Test func severityOrdersWarningThenErrorThenBlocking() {
    #expect(GuardrailSeverity.warning < .error)
    #expect(GuardrailSeverity.error < .blocking)
    #expect(GuardrailSeverity.warning < .blocking)
    #expect([GuardrailSeverity.blocking, .warning, .error].max() == .blocking)
    #expect(GuardrailSeverity.allCases == [.warning, .error, .blocking])
  }

  @Test func acceptedVerdictHasNoViolations() {
    let verdict = GuardrailVerdict.accepted
    #expect(verdict.isAccepted)
    #expect(!verdict.isRejected)
    #expect(verdict.severity == nil)
    #expect(verdict.rules.isEmpty)
  }

  @Test func violationsDriveSeverityAndRejection() {
    let warning = GuardrailVerdict(
      violations: [GuardrailViolation(rule: .tooLong, severity: .warning)])
    #expect(!warning.isAccepted)
    #expect(!warning.isRejected)
    #expect(warning.severity == .warning)

    let mixed = GuardrailVerdict(violations: [
      GuardrailViolation(rule: .tooLong, severity: .warning),
      GuardrailViolation(rule: .factAdded, severity: .error),
    ])
    #expect(mixed.isRejected)
    #expect(mixed.severity == .error)
    #expect(mixed.rules == [.tooLong, .factAdded])
  }

  @Test func fakeAcceptsUserAuthoredTextWhateverTheScript() {
    let policy = FakeGuardrailPolicy(
      defaultVerdict: GuardrailVerdict(
        violations: [GuardrailViolation(rule: .medicalClaim, severity: .blocking)])
    )
    let userText = Candidate(text: "edited", isUserAuthored: true)
    #expect(policy.validate(userText, input: "fragment") == .accepted)

    let modelText = Candidate(text: "generated")
    #expect(!policy.validate(modelText, input: "fragment").isAccepted)
  }

  @Test func fakeScriptsVerdictsByTextAndFallsBackToDefault() {
    let scripted = GuardrailVerdict(
      violations: [GuardrailViolation(rule: .numberAdded, severity: .error)])
    let policy = FakeGuardrailPolicy(
      defaultVerdict: .accepted, verdictsByText: ["two coffees": scripted])
    #expect(policy.validate(Candidate(text: "two coffees"), input: "coffee") == scripted)
    #expect(policy.validate(Candidate(text: "one coffee"), input: "coffee") == .accepted)
    #expect(policy.validate(text: "two coffees", input: "coffee") == scripted)
  }

  @Test func fakeCanStopPassingUserTextThrough() {
    let policy = FakeGuardrailPolicy(
      defaultVerdict: GuardrailVerdict(
        violations: [GuardrailViolation(rule: .unsafeContent, severity: .blocking)]),
      passesUserAuthoredText: false
    )
    let userText = Candidate(text: "edited", isUserAuthored: true)
    #expect(policy.validate(userText, input: "fragment").severity == .blocking)
  }

  @Test func rulesHaveStableUniqueRawValues() {
    let rawValues = GuardrailRule.allCases.map(\.rawValue)
    #expect(Set(rawValues).count == rawValues.count)
    #expect(rawValues.contains("negationLost"))
    #expect(rawValues.contains("numberAdded"))
    #expect(rawValues.contains("medicalClaim"))
    #expect(rawValues.contains("malformedOutput"))
  }
}
