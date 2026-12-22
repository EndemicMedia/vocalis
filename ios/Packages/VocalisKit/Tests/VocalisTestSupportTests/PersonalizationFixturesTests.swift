import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private struct PersonalizationFixtureFile: Decodable {
  let version: Int
  let locales: [PersonalizationLocaleFixture]
}

@Suite("Personalization fixtures (V5-T10)")
struct PersonalizationFixturesTests {
  @Test func jsonMirrorsSwiftFixtures() throws {
    let data = try loadRepositoryFixtureData(
      "TestFixtures/personalization/personalization-fixtures.json")
    let file = try JSONDecoder().decode(PersonalizationFixtureFile.self, from: data)

    #expect(file.version == 1)
    #expect(file.locales == PersonalizationFixtures.locales)
  }

  @Test func everyMVPLanguageHasValidContent() throws {
    #expect(PersonalizationFixtures.locales.map(\.language) == LanguageTag.mvpLanguages)
    for fixture in PersonalizationFixtures.locales {
      try fixture.style.validate()
      try fixture.context.validate()
      #expect(fixture.context.language == fixture.language)
      #expect(!fixture.vocabulary.isEmpty)
      for entry in fixture.vocabulary {
        try entry.validate()
        #expect(entry.language == fixture.language)
      }
      #expect(!fixture.feedback.isEmpty)
      for draft in fixture.feedback {
        try draft.validate()
        #expect(draft.language == fixture.language)
      }
      try ExpansionRequest(fragment: fixture.fragment, language: fixture.language).validate()
      try ContentLimits.validate(fixture.phrase)
    }
  }

  @Test(arguments: PersonalizationFixtures.locales)
  func seededServicesHoldTheFixture(fixture: PersonalizationLocaleFixture) async throws {
    let services = try await PersonalizationFixtures.makeServices(for: fixture)

    #expect(try await services.settings.profileBasics().primaryLanguage == fixture.language)
    #expect(try await services.profile.activeStyleProfile()?.content == fixture.style)
    #expect(
      try await services.contextPresets.selectedContextPreset()?.content == fixture.context)
    #expect(
      try await services.vocabulary.vocabulary(language: fixture.language).map(\.content)
        == fixture.vocabulary)
    #expect(
      try await services.feedback.learnedPreferences().items.map(\.text)
        == fixture.feedback.reversed().map(\.text))
    #expect(try await services.onboarding.onboardingState().isCompleted)
    #expect(
      try await !services.urgentPhrases.urgentPhrases(language: fixture.language).isEmpty)

    let firstRun = try await PersonalizationFixtures.makeServices(
      for: fixture, onboarded: false)
    #expect(try await firstRun.onboarding.onboardingState().nextStep == .privacy)
  }

  @Test func resetClearsSeededPersonalizationAndKeepsHistory() async throws {
    let fixture = PersonalizationFixtures.brazilianPortuguese
    let services = try await PersonalizationFixtures.makeServices(for: fixture)
    try await services.history.appendHistoryEntry(
      HistoryDraft(text: fixture.phrase, language: fixture.language, source: .text))

    try await services.profile.resetAllPersonalization()

    #expect(try await services.profile.activeStyleProfile() == nil)
    #expect(try await services.contextPresets.selectedContextPreset() == nil)
    #expect(try await services.vocabulary.vocabulary(language: nil).isEmpty)
    #expect(try await services.feedback.learnedPreferences().isEmpty)
    #expect(try await services.history.allHistoryEntries().map(\.text) == [fixture.phrase])
  }

  @Test func styleChangeShowsInTheNextExpansion() async throws {
    let fixture = PersonalizationFixtures.english
    let services = try await PersonalizationFixtures.makeServices(for: fixture)
    let expansion = FakeStyleEchoExpansionService()

    func expand() async throws -> String? {
      let style = try await services.profile.activeStyleProfile()
      let result = try await expansion.expand(
        ExpansionRequest(
          fragment: fixture.fragment, language: fixture.language, styleProfile: style))
      return result.candidates.first?.text
    }

    #expect(
      try await expand() == "want blue paint [warm short informal +instructions]")
    try await services.profile.selectStyleProfile(id: StyleProfile.builtInID(.formal))
    #expect(try await expand() == "want blue paint [formal medium formal]")
    try await services.profile.selectStyleProfile(id: nil)
    #expect(try await expand() == "want blue paint [default]")
  }

  @Test func quickWitAddsOnePlayfulCandidateExceptWhenUrgent() async throws {
    let expansion = FakeStyleEchoExpansionService()
    var request = ExpansionRequest(
      fragment: "hi", language: .english, isQuickWitEnabled: true)

    let playful = try await expansion.expand(request).candidates
    #expect(playful.map(\.isQuickWit) == [nil, true])

    request.isUrgent = true
    let urgent = try await expansion.expand(request).candidates
    #expect(urgent.map(\.toneHint) == [.urgent])
  }

  @Test func urgentPhrasesNeedNoExpansionWhenModelIsAbsent() async throws {
    let expansion = FakeStyleEchoExpansionService(isModelAvailable: false)
    let services = try await PersonalizationFixtures.makeServices(
      for: PersonalizationFixtures.english)

    #expect(
      try await !services.urgentPhrases.urgentPhrases(language: .english).isEmpty)
    #expect(await expansion.requests.isEmpty)
    await #expect(throws: ExpansionError.modelUnavailable) {
      try await expansion.expand(ExpansionRequest(fragment: "hi", language: .english))
    }
  }
}
