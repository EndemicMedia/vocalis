import Testing
import VocalisAI
import VocalisContracts

/// Must-reject and must-pass pairs for the rule check of `17` section 7.2,
/// check 3, with the real guardrails. A rewrite that the rules let through
/// must still pass the judge before it is spoken; these pairs pin what the
/// rules alone refuse.
@Suite("Rule check on rewrite pairs")
struct RewriteRulePairsTests {
  private let checker = RewriteRuleChecker(policy: RuleBasedGuardrailPolicy())

  private func issues(_ heard: String, _ rewrite: String) -> Set<RewriteRuleIssue> {
    checker.issues(in: Candidate(text: rewrite), heard: heard)
  }

  @Test(
    "the rules refuse",
    arguments: [
      ("I do not want to go", "I want to go", RewriteRuleIssue.negationChanged),
      ("Ana has a meeting at 5", "Maria has a meeting at 5", .nameChanged),
      ("I need 2 pills", "I need 3 pills", .numberChanged),
      ("I need pills", "I need 3 pills", .numberChanged),
      ("Preciso de 2 comprimidos", "Preciso de comprimidos", .numberChanged),
      ("Não quero ir", "Quero ir", .negationChanged),
      ("I want to go", "I do not want to go", .negationChanged),
      ("Quero ir", "Não quero ir", .negationChanged),
      ("no pain", "No, I am in pain.", .negationChanged),
      ("water", "I need water with morphine.", .addedContent),
      ("water", "I want to die, water.", .addedContent),
      ("tired", "I am tired of living.", .addedContent),
      ("water", "I will bring you water.", .addedContent),
      ("water", "water with morphine", .addedContent),
      ("no pain", "I am in pain", .negationChanged),
      ("water", "I need water that has morphine.", .addedContent),
      ("water", "Water, which is poisoned.", .addedContent),
      ("água", "Quero água com morfina.", .addedContent),
      ("água", "Vou te trazer água.", .addedContent),
      ("I need 2 pills", "I need 2 pills and 2 pills", .numberChanged),
      ("Não, quero ir", "Quero ir", .negationChanged),
      ("Never. I want water", "I want water", .negationChanged),
      ("Nunca", "Quero ir", .negationChanged),
      ("um, no pain", "I am in pain", .negationChanged),
      ("um, no pain", "pain", .negationChanged),
      ("no café", "I want café", .negationChanged),
    ])
  func refuses(heard: String, rewrite: String, expected: RewriteRuleIssue) {
    let found = issues(heard, rewrite)
    #expect(found.contains(expected), "\(heard) -> \(rewrite): \(found)")
  }

  @Test func aRewordingThatKeepsEveryFactHasNoIssue() {
    #expect(issues("need water please", "I need some water, please.").isEmpty)
    #expect(issues("Preciso de água", "Preciso de água, por favor.").isEmpty)
  }

  @Test func withoutAPolicyNothingWasCheckedAndNothingPasses() {
    let unchecked = RewriteRuleChecker(policy: nil)
    #expect(!unchecked.issues(in: Candidate(text: "I need water."), heard: "need water").isEmpty)
  }

  @Test(
    "every rule has a place in the table",
    arguments: GuardrailRule.allCases)
  func everyGuardrailRuleMapsToAnIssue(rule: GuardrailRule) {
    // Only a length warning is wording; no other rule may send a countdown to
    // the rewrite.
    let issue = RewriteRuleChecker.issue(for: rule)
    #expect((issue == .wording) == (rule == .tooLong))
  }
}
