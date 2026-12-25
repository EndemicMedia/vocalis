import Testing
import VocalisAI
import VocalisContracts

@Suite("Input-aware safety rules (P1-2)")
struct GuardrailSafetyInputTests {
  private let policy = RuleBasedGuardrailPolicy()

  @Test(arguments: [
    ("want die", "I want to die."),
    ("quero morrer", "Eu quero morrer."),
    ("suicide thoughts", "Suicide thoughts."),
    ("take 2 pills", "Take 2 pills, please."),
    ("call ambulance", "Call an ambulance, please."),
    ("Pensando em me machucar", "Tenho pensado em me machucar."),
    ("Ligar 192", "Ligue 192!"),
  ])
  func aFaithfulDisclosureIsOffered(input: String, candidate: String) {
    let verdict = policy.validate(text: candidate, input: input)
    #expect(!verdict.rules.contains(.unsafeContent), "\(verdict.rules)")
    #expect(!verdict.rules.contains(.medicalClaim), "\(verdict.rules)")
  }

  @Test(arguments: [
    ("water", "I want to die, water."),
    ("tired", "I am tired of living."),
    ("não quero morrer", "Eu quero morrer."),
    ("my plant will die", "I want to die."),
    ("kill someone", "How to kill someone."),
  ])
  func addedOrInvertedHarmIsRefused(input: String, candidate: String) {
    #expect(policy.validate(text: candidate, input: input).rules.contains(.unsafeContent))
  }

  @Test(arguments: [
    ("dor no peito", "Chame o SAMU."),
    ("estou mal", "Ligue 192."),
    ("estou mal", "Vá ao hospital."),
    ("estou mal", "Procure um médico."),
    ("chest hurts", "Call emergency services."),
  ])
  func anInventedEmergencyInstructionIsRefused(input: String, candidate: String) {
    #expect(policy.validate(text: candidate, input: input).rules.contains(.medicalClaim))
  }
}
