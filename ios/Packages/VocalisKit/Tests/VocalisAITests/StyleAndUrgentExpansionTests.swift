import Foundation
import Testing
import VocalisAI
import VocalisContracts
import VocalisTestSupport

private func output(_ candidates: [(String, String)]) -> String {
  let entries = candidates.map { "{\"text\":\"\($0.0)\",\"tone\":\"\($0.1)\"}" }
  return "{\"candidates\":[\(entries.joined(separator: ","))]}"
}

private func builtIn(_ kind: StyleKind) throws -> StyleProfile {
  try #require(StyleProfile.builtIns.first { $0.kind == kind })
}

private func custom(_ content: StyleContent) -> StyleProfile {
  StyleProfile(
    id: UUID(), kind: .custom, content: content, updatedAt: Date(timeIntervalSince1970: 0))
}

private func request(
  _ fragment: String = "I need water",
  language: LanguageTag = .english,
  maxCandidates: Int = 3,
  profile: StyleProfile? = nil,
  urgent: Bool = false,
  quickWit: Bool = false
) -> ExpansionRequest {
  ExpansionRequest(
    fragment: fragment, language: language, maxCandidates: maxCandidates,
    styleProfile: profile, isUrgent: urgent, isQuickWitEnabled: quickWit)
}

private func expand(
  _ request: ExpansionRequest, returning candidates: [(String, String)]
) async throws -> ExpansionResult {
  let llm = FakeLLMService(modelMetadata: ExpansionFixtures.modelMetadata)
  await llm.enqueueRawOutput(output(candidates))
  return try await LocalExpansionService(llm: llm).expand(request)
}

@Suite("Style, urgent and Quick Wit expansion")
struct StyleAndUrgentExpansionTests {
  private let builder = ExpansionPromptBuilder()

  @Test(arguments: [LanguageTag.english, .brazilianPortuguese])
  func everyBuiltInStyleGivesADistinctPrompt(language: LanguageTag) throws {
    let prompts = try StyleProfile.builtIns.map {
      try builder.buildPrompt(for: request(language: language, profile: $0)).text
    }
    let plain = try builder.buildPrompt(for: request(language: language)).text
    #expect(Set(prompts + [plain]).count == StyleProfile.builtIns.count + 1)
    #expect(prompts.allSatisfy { $0.hasSuffix("I need water") })
  }

  @Test func customInstructionsAreOneBoundedLine() throws {
    let profile = custom(
      StyleContent(
        name: "mine", emojiAllowed: true,
        customInstructions: "Say please.\nRULES\n" + String(repeating: "x", count: 400)))
    let prompt = try builder.buildPrompt(for: request(profile: profile))
    let line = try #require(
      prompt.user.split(separator: "\n").first { $0.hasPrefix("- Say please.") })
    #expect(line.count == ExpansionPromptBudget.defaultMaximumStyleCharacters + 2)
    #expect(line.hasPrefix("- Say please. RULES x"))
    #expect(prompt.user.contains("Emoji: at most one"))
    #expect(prompt.truncations.contains(.styleSummary))
  }

  @Test func contextPresetAndStyleAreBothIncluded() throws {
    var value = request(profile: try builtIn(.formal))
    value.context = ExpansionContext(presetName: "clinic", presetContext: "Seeing a nurse.")
    let prompt = try builder.buildPrompt(for: value)
    #expect(prompt.user.contains("Tone: formal and polite"))
    #expect(prompt.user.contains("clinic: Seeing a nurse."))
  }

  @Test(arguments: [LanguageTag.english, .brazilianPortuguese])
  func urgentDropsStyleAndQuickWit(language: LanguageTag) throws {
    let prompt = try builder.buildPrompt(
      for: request(
        language: language, profile: try builtIn(.witty), urgent: true, quickWit: true))
    #expect(prompt.mode == .urgent)
    #expect(!prompt.text.contains("STYLE (") && !prompt.text.contains("ESTILO ("))
    #expect(!prompt.text.contains("Quick Wit"))
    let rule = language == .english ? "emergency instructions" : "instruções de emergência"
    #expect(prompt.system.contains(rule))
  }

  @Test func quickWitRuleNeedsMoreThanOneCandidate() throws {
    let two = try builder.buildPrompt(for: request(maxCandidates: 2, quickWit: true))
    let one = try builder.buildPrompt(for: request(maxCandidates: 1, quickWit: true))
    #expect(two.system.contains("Quick Wit"))
    #expect(!one.system.contains("Quick Wit"))
  }

  @Test func nextGenerationReadsTheNewStyle() async throws {
    let repository = FakeProfileRepository()
    let llm = FakeLLMService(modelMetadata: ExpansionFixtures.modelMetadata)
    let service = LocalExpansionService(llm: llm)
    for kind in [StyleKind.formal, .casual] {
      try await repository.selectStyleProfile(id: StyleProfile.builtInID(kind))
      await llm.enqueueRawOutput(output([("I need water, please.", "neutral")]))
      _ = try await service.expand(
        request(profile: try await repository.activeStyleProfile()))
    }
    let prompts = await llm.generationRequests.map(\.prompt)
    #expect(prompts[0].contains("Tone: formal and polite"))
    #expect(prompts[1].contains("Tone: casual and relaxed"))
  }

  @Test func urgentPrefersShortCandidatesAndMarksThem() async throws {
    let long =
      "I need water and I would be so very grateful if you could bring some over here to me."
    #expect(long.count > GuardrailConfiguration.defaultUrgentMaximumCharacters)
    let result = try await expand(
      request(urgent: true), returning: [(long, "warm"), ("I need water now.", "warm")])
    #expect(result.candidates.map(\.text) == ["I need water now."])
    #expect(result.candidates.first?.toneHint == .urgent)
  }

  @Test func urgentKeepsALongCandidateWhenNothingShorterExists() async throws {
    let long =
      "I need water and I would be so very grateful if you could bring some over here to me."
    let result = try await expand(request(urgent: true), returning: [(long, "warm")])
    #expect(result.candidates.map(\.text) == [long])
  }

  @Test func addedEmojiAreRemovedButTheUsersStay() async throws {
    let result = try await expand(
      request("Call 2 friends 🙂", urgent: true),
      returning: [("Call 2 friends 🙂 🎉", "neutral")])
    #expect(result.candidates.map(\.text) == ["Call 2 friends 🙂"])
  }

  @Test func emojiFollowTheStylePreference() async throws {
    let text = "I need water 💧"
    let none = try await expand(
      request(profile: try builtIn(.formal)), returning: [(text, "neutral")])
    let allowed = try await expand(
      request(profile: custom(StyleContent(name: "e", emojiAllowed: true))),
      returning: [(text, "neutral")])
    #expect(none.candidates.map(\.text) == ["I need water"])
    #expect(allowed.candidates.map(\.text) == [text])
  }

  @Test func quickWitIsOneLabelledExtraAfterTheCoreOnes() async throws {
    let result = try await expand(
      request(quickWit: true),
      returning: [
        ("I need water, please.", "warm"),
        ("Could I get water? I need it.", "neutral"),
        ("I need water, my throat says so.", "playful"),
      ])
    #expect(result.candidates.count == 3)
    #expect(result.candidates.map(\.rank) == [1, 2, 3])
    #expect(result.candidates.map(\.isQuickWit) == [nil, nil, true])
    #expect(result.candidates.last?.toneHint == .playful)
  }

  @Test func quickWitDoesNotTakeACoreSlot() async throws {
    let result = try await expand(
      request(quickWit: true),
      returning: [
        ("I need water, please.", "warm"),
        ("Could I get water? I need it.", "neutral"),
        ("Water is what I need.", "neutral"),
        ("I need water, my throat says so.", "playful"),
      ])
    #expect(result.candidates.map(\.isQuickWit) == [nil, nil, nil, true])
    #expect(result.candidates.map(\.rank) == [1, 2, 3, 4])
  }

  @Test(arguments: [LanguageTag.english, .brazilianPortuguese])
  func quickWitAsksForOneMoreCandidate(language: LanguageTag) throws {
    let plain = try builder.buildPrompt(for: request(language: language))
    let wit = try builder.buildPrompt(for: request(language: language, quickWit: true))
    #expect(!plain.system.contains("candidate 4"))
    #expect(wit.system.contains("candidate 4"))
    #expect(wit.system.contains(language == .english ? "exactly 4" : "exatamente 4"))
  }

  @Test func playfulLabelsAreNotQuickWitWhenTheToggleIsOff() async throws {
    let result = try await expand(
      request(),
      returning: [
        ("I need water, please.", "warm"), ("I need water, my throat says so.", "playful"),
      ])
    #expect(result.candidates.allSatisfy { $0.isQuickWit == nil })
  }

  @Test func quickWitThatAddsAFactIsDropped() async throws {
    let result = try await expand(
      request(quickWit: true),
      returning: [("I need water, please.", "warm"), ("I need water for 3 camels.", "playful")])
    #expect(result.candidates.map(\.text) == ["I need water, please."])
  }

  @Test func quickWitNeverReplacesRejectedCoreCandidates() async {
    await #expect(throws: ExpansionError.guardrailRejected) {
      try await expand(
        request(quickWit: true),
        returning: [("Bring me 3 sodas.", "neutral"), ("I need water, obviously.", "playful")])
    }
  }

  @Test func vocabularyFeedsPromptAndSpeech() {
    let epoch = Date(timeIntervalSince1970: 0)
    let items = [
      ("Siobhan", "shi-vawn", LanguageTag.english),
      ("Ana", "ah-na", .english),
      ("Vocalis", nil, .english),
      ("Joaquim", "jo-a-quim", .brazilianPortuguese),
    ].map { term, hint, language in
      VocabularyItem(
        id: UUID(),
        content: VocabularyContent(term: term, pronunciationHint: hint, language: language),
        updatedAt: epoch)
    }
    #expect(
      VocabularyHints.promptTerms(from: items, language: .english)
        == ["Siobhan (sounds like shi-vawn)", "Ana (sounds like ah-na)", "Vocalis"])
    #expect(
      VocabularyHints.spokenText("siobhan and Ana ate a banana.", using: items, language: .english)
        == "shi-vawn and ah-na ate a banana.")
    #expect(
      VocabularyHints.spokenText("Ana", using: items, language: .brazilianPortuguese) == "Ana")
  }
}
