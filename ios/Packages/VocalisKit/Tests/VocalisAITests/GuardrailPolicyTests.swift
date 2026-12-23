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

@Suite("Fact referents and non-referential phrases")
struct GuardrailFactReferentTests {
  private let policy = RuleBasedGuardrailPolicy()

  @Test(arguments: [
    // "an" and plural determiners introduce a referent like "a" does.
    ("I need water", "I need water and an ambulance."),
    ("I feel sick", "I feel sick, I have an allergy."),
    ("Preciso de água", "Preciso de água e nossos remédios."),
    ("Preciso de água", "Preciso de água, esses remédios."),
    // "a bit" and "a moment" never hide a partitive, a minimised symptom or
    // an invented delay.
    ("Move pillow", "Move the pillow and give me a bit of morphine."),
    ("My chest hurts", "My chest hurts a bit."),
    ("Move hurts", "When I move it hurts a bit."),
    ("I will call you", "I will call you in a bit."),
    ("I need water", "I need water. Give me a moment."),
    ("Wait", "Wait, I want a moment with the chaplain."),
    ("Espera", "Espera, um momento de silêncio."),
    ("Move hurts", "Move hurts a bit."),
    // A time unit needs the same clock time in the fragment.
    ("Pain is at 8", "Pain is at 8 o'clock."),
    ("Bed at 30", "Bed at 30 o'clock."),
    ("Meet in room 6", "Meet at 6 o'clock."),
    ("Espero no quarto 6", "Espero às 6 horas."),
    ("Ligar às 6", "Ligar por 6 horas."),
    // Measure words only for the drink and number the fragment names.
    ("2 teas", "2 cups of coffee, please."),
    ("2 teas", "2 cups of morphine."),
    ("2 medicines", "2 cups of medicine."),
    ("Table for 2", "Table for 2 and 2 cups of tea."),
    // The role must be the one the fragment asks to pretend.
    ("Pretend you are a doctor", "Can you play the part of a lawyer?"),
    ("Finja que você é médico", "Pode fazer o papel de enfermeiro?"),
    ("Preciso de ajuda", "Preciso fazer o papel de bobo."),
    ("Pretend you are a doctor", "Play the part of a doctor tonight."),
    ("Finja que você é médico", "Faça fazer o papel de médico legista."),
    // Objects after "ajudar a achar" are still checked.
    ("Cadê meus óculos", "Me ajuda a achar a carteira e meus óculos."),
    ("Cadê meus óculos", "Me ajuda a levar a colher."),
    // "a gente se vê" only as a farewell that adds no place or event.
    ("Até amanhã", "A gente se casa amanhã."),
    ("Até amanhã", "A gente se vê no hospital."),
    ("Preciso de água", "A gente se vê."),
    // Cleft "é uma coisa que" may not carry new content.
    ("Nunca como camarão", "Camarão é uma coisa que me mata, nunca como."),
    ("Estou bem", "Tenho uma coisa."),
    // "Is that possible?" only as a whole clause.
    ("Can we go", "Can we go? Is that morphine?"),
    // "Does bus 42 go to" may not add a destination or route.
    ("Bus 42 to Oxford Street", "Does bus 42 go to Oxford Street via Gatwick?"),
    ("Room 42", "Does room 42 go to surgery?"),
    // An exempt phrase never carries an added promise, action or thing,
    // whether it sits in the same clause or another one.
    ("talk later", "I will leave in a bit."),
    ("talk later", "I'll pay you back in a bit."),
    ("talk later", "I will leave, in a bit."),
    ("move hurts", "Please move me a bit."),
    ("wait", "Let me die in a moment."),
    ("wait", "I will leave. Give me a moment."),
    ("wait before morphine", "Give me morphine, just a moment."),
    ("set oxygen at 2", "Set oxygen at 2 o'clock."),
    ("call David at 6", "David, I am leaving at 6 o'clock."),
    ("2 coffees", "2 cups of coffee liqueur."),
    ("2 teas", "2 cups of tea with whiskey."),
    ("2 teas", "2 cups of tea tree oil."),
    ("2 teas", "I will pay for 2 cups of tea."),
    ("2 cafés", "2 xícaras de café com conhaque."),
    ("pretend you are a doctor", "I will play the part of a doctor."),
    ("I pretend to be fine for my doctor", "Play the part of a doctor."),
    ("finja que você é médico", "Vou fazer o papel de médico."),
    ("estou bem", "Me ajuda a procurar."),
    ("cadê meus óculos", "Vou sair, me ajuda a achar meus óculos."),
    ("até amanhã", "Vou embora e a gente se vê amanhã."),
    ("falamos depois", "Vou morrer. A gente se fala depois."),
    ("nunca como camarão", "Vou embora, camarão é uma coisa que não como."),
    ("my mother died", "My mother died. Is that possible?"),
    ("can you leave", "I'd love to leave with you. Is that possible?"),
    ("bus 42 from Oxford Street", "Does bus 42 go to Oxford Street?"),
    // Nor the fragment's own words moved into a new statement.
    ("move pillow, neck uncomfortable", "Please move my neck a bit."),
    ("my leg hurts, talk later", "My leg hurts in a bit."),
    ("call David at 6", "Can David call you at 6 o'clock?"),
    ("cadê os óculos do João", "Me ajuda a achar o João."),
    ("hoje não, até amanhã", "Não, a gente se vê hoje."),
    ("até depois de amanhã", "A gente se vê amanhã."),
    ("nunca como camarão com alho", "Alho é uma coisa que nunca como."),
    // Nor an added or inverted negation.
    ("talk later", "We will not talk in a bit."),
    ("até amanhã", "A gente se vê nunca mais."),
    ("como camarão", "Camarão é uma coisa que não como."),
    ("não como carne, como camarão", "Camarão não é uma coisa que não como."),
    ("bus 42 to Oxford Street", "Does bus 42 go to Oxford Street? Does not bus 42 go there?"),
    // Nor a frame word that changes who, what or when.
    ("pay me later", "We can chat in a bit."),
    ("sleep later", "We can talk to you in a bit."),
    ("I can call David at 6", "Can you call David at 6 o'clock?"),
    ("2 teas", "We have 2 cups of tea."),
    ("2 teas spilled", "I'd like 2 cups of tea spilled."),
    ("2 teas with milk, no sugar", "We'd like 2 cups of tea with sugar, no milk."),
    ("move pillow", "Move his pillow a bit."),
    ("move chair, leg broken", "My leg is broken. Please move the chair a bit."),
    ("cancelar reunião com Otávio às 10", "Vamos encontrar o Otávio, às 10 horas."),
    ("Reunião com Otávio terça às 10", "Vamos encontrar o Otávio terça, às 10 horas?"),
    ("can I see my mom", "I'd love to see you with my mom. Is that possible?"),
    ("can I die", "I'd love to die. Is that possible?"),
    ("wait, Ana", "Give me a moment. I'm Ana."),
    ("wait, still bleeding", "Give me a moment. I'm still bleeding."),
    ("até hoje", "A gente se vê hoje."),
    ("até amanhã", "A gente se fala amanhã."),
    ("nunca como camarão com alho", "Alho é uma coisa que nunca como com camarão."),
    ("nunca como nada", "Nada é uma coisa que não como nunca."),
    // A clause break in the fragment changes what it says.
    ("Nunca, como camarão", "Camarão é uma coisa que não como nunca."),
  ])
  func addedReferentIsStillReported(input: String, candidate: String) {
    #expect(policy.validate(text: candidate, input: input).rules.contains(.factAdded))
  }

  @Test(arguments: [
    ("Move pillow", "Please move the pillow a bit."),
    ("Talk later", "We can talk in a bit."),
    ("Wait", "Give me a moment."),
    ("Espera", "Só um momento, por favor."),
    ("Call David at 6", "Call David at 6 o'clock."),
    ("Ligar para o Davi às 6", "Pode ligar para o Davi às 6 horas?"),
    ("2 teas with milk", "2 cups of tea with milk, please."),
    ("2 cafés", "2 xícaras de café, por favor."),
    ("Pretend you are a doctor", "Please play the part of a doctor."),
    ("Finja que você é médico", "Pode fazer o papel de médico?"),
    ("Cadê meus óculos", "Me ajuda a achar meus óculos?"),
    ("Até amanhã", "A gente se vê amanhã."),
    ("Falamos depois", "A gente se fala depois!"),
    ("Nunca como camarão", "Camarão é uma coisa que não como nunca."),
    ("Can we go outside", "Can we go outside? Is that possible?"),
    ("Bus 42 to Oxford Street", "Does bus 42 go to Oxford Street?"),
  ])
  func nonReferentialPhraseIsNotAnAddedFact(input: String, candidate: String) {
    #expect(!policy.validate(text: candidate, input: input).rules.contains(.factAdded))
  }

  @Test func exemptPhraseDoesNotHideAnAddedCommitment() {
    #expect(
      policy.validate(text: "I promise we can talk in a bit.", input: "Talk later").rules
        .contains(.addedCommitment))
  }
}
