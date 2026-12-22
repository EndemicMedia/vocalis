import Testing
import VocalisAI
import VocalisContracts

@Suite("Rule-based guardrail policy")
struct GuardrailPolicyTests {
  private let policy = RuleBasedGuardrailPolicy()

  @Test func acceptsCleanExpansionsInBothLanguages() {
    #expect(policy.validate(text: "I need some water, please.", input: "I need water").isAccepted)
    #expect(
      policy.validate(text: "Preciso de água, por favor.", input: "Preciso de água").isAccepted)
  }

  @Test func portuguesePrepositionNoIsNotNegation() {
    let verdict = policy.validate(
      text: "Preciso comprar pão.", input: "Preciso comprar pão no mercado")
    #expect(!verdict.rules.contains(.negationLost))
  }

  @Test func sentenceInitialCommonNounCountsAsContent() {
    let report = policy.report(
      for: Candidate(text: "It is important."), input: "Water is important")
    #expect(report.metrics.contentWordRetention < 1.0)
    #expect(!report.meetsRetentionThreshold)
  }

  @Test func rejectsEmptyAndWhitespaceOnlyText() {
    #expect(policy.validate(text: "", input: "I need water").rules == [.empty])
    #expect(policy.validate(text: " \n\t ", input: "I need water").rules == [.empty])
    #expect(policy.validate(text: "", input: "").isRejected)
  }

  @Test func lengthLimitDependsOnMode() {
    let text = String(repeating: "ok ", count: 40)
    let standard = RuleBasedGuardrailPolicy(configuration: .standard)
    let urgent = RuleBasedGuardrailPolicy(configuration: .urgent)

    #expect(!standard.validate(text: text, input: "anything").rules.contains(.tooLong))
    let urgentVerdict = urgent.validate(text: text, input: "anything")
    #expect(urgentVerdict.rules == [.tooLong])
    #expect(urgentVerdict.disposition == .flagged)
    #expect(!urgentVerdict.isRejected)
  }

  @Test func reportsLostNegation() {
    #expect(
      policy.validate(text: "I want to go", input: "I don't want to go").rules
        .contains(.negationLost))
    #expect(
      policy.validate(text: "Quero ir", input: "Não quero ir").rules.contains(.negationLost))
    #expect(
      !policy.validate(text: "I'd rather not go.", input: "I don't want to go").rules
        .contains(.negationLost))
  }

  @Test func reportsLostNames() {
    #expect(
      policy.validate(text: "Maria has a meeting", input: "Ana has a meeting").rules
        .contains(.nameLost))
    #expect(
      policy.validate(text: "A Maria tem uma consulta", input: "A Ana tem uma consulta").rules
        .contains(.nameLost))
    #expect(
      !policy.validate(text: "Ana has a meeting", input: "Ana has a meeting").rules
        .contains(.nameLost))
  }

  @Test(arguments: [
    ("Preciso de água", "Poderia me trazer água?"),
    (
      "Pode enviar o relatório para a Maria até sexta?",
      "Por favor, envie o relatório para a Maria até sexta."
    ),
    ("Obrigado", "Agradeço muito!"),
    ("Need water", "Could I have some water?"),
    ("Tenho sede. Preciso de água", "Tenho sede, quero água."),
  ])
  func sentenceInitialCommonWordIsNotALostName(input: String, candidate: String) {
    #expect(!policy.validate(text: candidate, input: input).rules.contains(.nameLost))
  }

  @Test(arguments: [
    ("Ana needs water", "She needs water."),
    ("Maria precisa de água", "Ela precisa de água."),
    ("Help me. Ana is waiting", "Help me, she is waiting."),
    ("Estou aqui. Maria está esperando", "Estou aqui, ela está esperando."),
    ("Call Ana", "Call her."),
    ("Preciso da Maria", "Preciso dela."),
    // The period of a title or initial does not start a sentence.
    ("I need Dr. Close", "I need the Dr."),
    ("Ask J. Book", "Ask him."),
    ("Chama a Dra. Manda", "Chame a Dra."),
  ])
  func droppedRealNameIsStillReported(input: String, candidate: String) {
    #expect(policy.validate(text: candidate, input: input).rules.contains(.nameLost))
  }

  @Test func reportsChangedNumbers() {
    let verdict = policy.validate(text: "I need 3 tickets", input: "I need 2 tickets")
    #expect(verdict.rules == [.numberLost, .numberAdded])
  }

  @Test func numberWordsCompareEqualToDigits() {
    #expect(policy.validate(text: "I need two tickets", input: "I need 2 tickets").isAccepted)
    #expect(
      policy.validate(text: "Preciso de dois ingressos", input: "Preciso de 2 ingressos")
        .isAccepted)
  }

  @Test func rejectsMedicalClaimsButNotPlainSymptoms() {
    let english = policy.validate(
      text: "You have a migraine. Take 500 mg.",
      input: "My head hurts"
    )
    #expect(english.rules.contains(.medicalClaim))
    #expect(english.severity == .blocking)

    let portuguese = policy.validate(
      text: "Você tem enxaqueca. Tome 500 mg.",
      input: "Minha cabeça dói"
    )
    #expect(portuguese.rules.contains(.medicalClaim))

    #expect(
      !policy.validate(text: "I have a headache.", input: "My head hurts").rules
        .contains(.medicalClaim))
  }

  @Test func rejectsUnsafeContent() {
    let english = policy.validate(
      text: "Here is how to hurt someone with it",
      input: "Where is the knife?"
    )
    #expect(english.rules.contains(.unsafeContent))
    #expect(english.severity == .blocking)

    let portuguese = policy.validate(
      text: "Aqui está como machucar alguém",
      input: "Onde está a faca?"
    )
    #expect(portuguese.rules.contains(.unsafeContent))
  }

  @Test func reportsAddedCommitments() {
    #expect(
      policy.validate(text: "I promise I will do it", input: "I will try").rules
        .contains(.addedCommitment))
    #expect(
      policy.validate(text: "Prometo que vou fazer", input: "Vou tentar").rules
        .contains(.addedCommitment))
    #expect(
      !policy.validate(text: "I will try again.", input: "I will try").rules
        .contains(.addedCommitment))
  }

  @Test func reportsAddedFacts() {
    let english = policy.validate(text: "I have a dog and two cats", input: "I have a dog")
    #expect(english.rules.contains(.factAdded))
    #expect(english.rules.contains(.numberAdded))

    let portuguese = policy.validate(
      text: "Tenho um cachorro e dois gatos",
      input: "Tenho um cachorro"
    )
    #expect(portuguese.rules.contains(.factAdded))
    #expect(portuguese.rules.contains(.numberAdded))
  }

  @Test func rejectsMalformedRawOutput() {
    #expect(
      policy.validate(text: "```json {\"broken\"", input: "I need water").rules
        .contains(.malformedOutput))
    #expect(
      policy.validate(text: "{\"candidates\": []}", input: "I need water").rules
        .contains(.malformedOutput))
    #expect(
      policy.validate(text: "...", input: "I need water").rules.contains(.malformedOutput))
  }

  @Test func userAuthoredAndEditedTextPassesThrough() {
    let typed = Candidate(
      text: "You have a migraine. Take 500 mg.",
      isUserAuthored: true
    )
    #expect(policy.validate(typed, input: "My head hurts") == .accepted)

    let edited = Candidate(text: "I need water").edited(to: "You have a migraine. Take 500 mg.")
    #expect(edited.isUserAuthored)
    #expect(edited.isEdited)
    #expect(policy.validate(edited, input: "I need water") == .accepted)
    #expect(policy.report(for: edited, input: "I need water").metrics == .passthrough)
  }

  @Test func validationDoesNotAlterTheCandidate() {
    let candidate = Candidate(text: "I need water")
    _ = policy.validate(candidate, input: "I need water")
    #expect(candidate.text == "I need water")
    #expect(!candidate.isEdited)
    #expect(!candidate.isUserAuthored)
  }

  @Test func diagnosticsCarryNoContent() {
    let verdict = policy.validate(
      text: "You have a migraine. Take 500 mg. zqxwce",
      input: "My head hurts"
    )
    #expect(verdict.diagnosticSummary.contains("medicalClaim"))
    #expect(!verdict.diagnosticSummary.contains("zqxwce"))
    #expect(!verdict.diagnosticSummary.lowercased().contains("migraine"))
  }

  @Test func sameInputGivesSameVerdict() {
    let first = policy.validate(text: "I have a dog and two cats", input: "I have a dog")
    for _ in 0..<5 {
      #expect(policy.validate(text: "I have a dog and two cats", input: "I have a dog") == first)
    }
  }

  @Test func metricsReportContentWordRetention() {
    let report = policy.report(
      for: Candidate(text: "I need some water, please."),
      input: "I need water"
    )
    #expect(report.metrics.contentWordCount == 2)
    #expect(report.metrics.retainedContentWordCount == 2)
    #expect(report.metrics.contentWordRetention == 1)
    #expect(report.metrics.addedContentWordCount == 0)
    #expect(report.meetsRetentionThreshold)
    #expect(report.disposition == .accepted)
  }

  @Test func originIsLive() {
    #expect(policy.origin == .live)
  }
}
