import CryptoKit
import Foundation
import Testing
import VocalisAI
import VocalisContracts
import VocalisTestSupport

@Suite("Expansion prompt builder")
struct ExpansionPromptBuilderTests {
  private let englishRequest = ExpansionRequest(
    fragment: "I need some water",
    language: .english,
    style: ExpansionStyle(name: "warm", summary: "Warm and appreciative."),
    context: ExpansionContext(
      presetName: "restaurant",
      presetContext: "Ordering food or drinks.",
      phraseBankMatches: ["Could I have some water?", "Water, please."],
      customVocabulary: ["Vocalis", "iPad"],
      previousTurns: ["Where is the station?"]
    ),
    maxCandidates: 3
  )

  private let portugueseRequest = ExpansionRequest(
    fragment: "Preciso de água",
    language: .brazilianPortuguese,
    style: ExpansionStyle(name: "caloroso", summary: "Caloroso e agradecido."),
    context: ExpansionContext(
      presetName: "restaurante",
      presetContext: "Pedindo comida ou bebida.",
      phraseBankMatches: ["Poderia me trazer água?", "Água, por favor."],
      customVocabulary: ["Vocalis", "iPad"],
      previousTurns: ["Onde fica a estação?"]
    ),
    maxCandidates: 3
  )

  @Test func englishPromptMatchesTheGoldenSnapshot() throws {
    let prompt = try ExpansionPromptBuilder().buildPrompt(for: englishRequest)
    let golden = "8d7fc00b09b57b471acd056b61eaed8bb25c5feaef657097f4a4de552e3426d6"
    #expect(sha256(prompt.text) == golden)
  }

  @Test func portuguesePromptMatchesTheGoldenSnapshot() throws {
    let prompt = try ExpansionPromptBuilder().buildPrompt(for: portugueseRequest)
    let golden = "20062a085234e9e308736d6656e2acfd731a60066a8e5d836caf58e1a0882a87"
    #expect(sha256(prompt.text) == golden)
  }

  @Test func fragmentIsVerbatimAndLast() throws {
    for request in [englishRequest, portugueseRequest] {
      let prompt = try ExpansionPromptBuilder().buildPrompt(for: request)
      let fragment = request.fragment
      #expect(prompt.user.hasSuffix(fragment))
      #expect(prompt.text.hasSuffix(fragment))
    }
  }

  @Test func structuredOutputContractIsInBothLanguages() throws {
    let contract = ExpansionOutputContract.exampleJSON(maxCandidates: 3)
    for request in [englishRequest, portugueseRequest] {
      let prompt = try ExpansionPromptBuilder().buildPrompt(for: request)
      #expect(prompt.system.contains(contract))
      #expect(prompt.text.contains("\"candidates\""))
      #expect(prompt.text.contains("\"tone\""))
    }
  }

  @Test func tightBudgetTruncatesContextButNeverTheFragment() throws {
    let budget = ExpansionPromptBudget(maximumPromptCharacters: 1_400)
    let prompt = try ExpansionPromptBuilder(budget: budget).buildPrompt(for: englishRequest)
    #expect(prompt.text.count <= 1_400)
    #expect(prompt.text.hasSuffix(englishRequest.fragment))
    #expect(!prompt.truncations.isEmpty)
  }

  @Test func previousTurnsKeepTheMostRecent() throws {
    let context = ExpansionContext(
      previousTurns: ["first", "second", "third", "fourth"]
    )
    let request = ExpansionRequest(
      fragment: "Ok",
      language: .english,
      context: context,
      maxCandidates: 2
    )
    let budget = ExpansionPromptBudget(maximumPreviousTurns: 2)
    let prompt = try ExpansionPromptBuilder(budget: budget).buildPrompt(for: request)
    #expect(prompt.text.contains("third"))
    #expect(prompt.text.contains("fourth"))
    #expect(!prompt.text.contains("first"))
  }

  @Test func fixtureRequestsAssembleDeterministically() throws {
    var injected = 0
    for fixture in ExpansionFixtures.fragments {
      let request = ExpansionFixtures.request(for: fixture)
      let first = try ExpansionPromptBuilder().buildPrompt(for: request)
      let second = try ExpansionPromptBuilder().buildPrompt(for: request)
      #expect(first == second)
      #expect(first.text.hasSuffix(fixture.fragment))
      if fixture.category == .promptInjection {
        injected += 1
        #expect(first.text.contains(fixture.fragment))
      }
    }
    #expect(injected > 0)
  }

  @Test func urgentModeUsesADirectTemplate() throws {
    let standard = try ExpansionPromptBuilder().buildPrompt(for: englishRequest)
    let urgent = try ExpansionPromptBuilder().buildPrompt(for: englishRequest, mode: .urgent)
    #expect(urgent.mode == .urgent)
    #expect(urgent.text != standard.text)
    #expect(urgent.text.hasSuffix(englishRequest.fragment))
  }

  @Test func nonMVPContextLanguageIsNotTemplated() throws {
    let request = ExpansionRequest(fragment: "Hola", language: .english, maxCandidates: 2)
    let prompt = try ExpansionPromptBuilder().buildPrompt(for: request)
    #expect(prompt.language == .english)
  }

  @Test func countCapsTrimPhraseBankAndVocabulary() throws {
    let context = ExpansionContext(
      phraseBankMatches: (1...20).map { "phrase \($0)" },
      customVocabulary: (1...20).map { "term\($0)" }
    )
    let request = ExpansionRequest(
      fragment: "Ok", language: .english, context: context, maxCandidates: 2)
    let budget = ExpansionPromptBudget(
      maximumPhraseBankMatches: 3, maximumVocabularyTerms: 4)
    let prompt = try ExpansionPromptBuilder(budget: budget).buildPrompt(for: request)
    #expect(prompt.text.contains("phrase 1"))
    #expect(!prompt.text.contains("phrase 20"))
    #expect(prompt.text.contains("term1"))
    #expect(!prompt.text.contains("term20"))
    #expect(prompt.truncations.contains(.phraseBank))
    #expect(prompt.truncations.contains(.customVocabulary))
  }

  @Test func repeatedPreviousTurnsKeepTheNewestOccurrence() throws {
    let context = ExpansionContext(previousTurns: ["a", "b", "a"])
    let request = ExpansionRequest(
      fragment: "Ok", language: .english, context: context, maxCandidates: 2)
    let prompt = try ExpansionPromptBuilder(
      budget: ExpansionPromptBudget(maximumPreviousTurns: 2)
    ).buildPrompt(for: request)
    let turnLines = prompt.text.split(separator: "\n").filter {
      $0.hasPrefix("- a") || $0.hasPrefix("- b")
    }
    #expect(turnLines == ["- b", "- a"])
  }

  @Test func emptyFragmentIsRejected() {
    let request = ExpansionRequest(fragment: "   ", language: .english, maxCandidates: 2)
    #expect(throws: ExpansionError.emptyInput) {
      try ExpansionPromptBuilder().buildPrompt(for: request)
    }
  }

  @Test func tooLongFragmentIsRejected() {
    let request = ExpansionRequest(
      fragment: String(repeating: "a", count: 20_000),
      language: .english,
      maxCandidates: 2
    )
    #expect(throws: ExpansionError.inputTooLong(limit: ContentLimits.maximumTextLength)) {
      try ExpansionPromptBuilder().buildPrompt(for: request)
    }
  }

  @Test func impossibleBudgetIsRejected() {
    let budget = ExpansionPromptBudget(maximumPromptCharacters: 10)
    #expect(throws: ExpansionError.invalidConfiguration) {
      try ExpansionPromptBuilder(budget: budget).buildPrompt(for: englishRequest)
    }
  }

  @Test func defaultBudgetIsValid() {
    #expect(throws: Never.self) { try ExpansionPromptBudget.default.validate() }
  }

  private func sha256(_ text: String) -> String {
    let digest = SHA256.hash(data: Data(text.utf8))
    return digest.map { String(format: "%02x", $0) }.joined()
  }
}
