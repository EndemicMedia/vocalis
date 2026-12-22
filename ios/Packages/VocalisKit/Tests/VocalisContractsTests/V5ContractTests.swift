import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("V5 contracts and fakes")
struct V5ContractTests {
  @Test func environmentWiresEveryV5Fake() {
    let environment = AppEnvironment(
      runMode: .test,
      profileRepository: FakeProfileRepository(),
      contextPresetRepository: FakeContextPresetRepository(),
      vocabularyRepository: FakeVocabularyRepository(),
      feedbackStore: FakePersonalizationFeedbackStore(),
      urgentPhraseProvider: FakeUrgentPhraseProvider(),
      onboardingStateStore: FakeOnboardingStateStore())
    #expect(environment.services.count == 6)
    #expect(environment.wiresOnlyAllowedServices)
    #expect(AppEnvironment.test.profileRepository == nil)
  }

  @Test func styleSelectionEditAndDelete() async throws {
    let repository: any ProfileRepository = FakeProfileRepository()
    #expect(try await repository.styleProfiles().map(\.kind) == StyleKind.builtIns)
    #expect(try await repository.activeStyleProfile() == nil)

    let custom = try await repository.addStyleProfile(
      StyleContent(name: "Mine", customInstructions: "  keep spaces  "))
    #expect(custom.content.customInstructions == "  keep spaces  ")
    try await repository.selectStyleProfile(id: custom.id)
    try await repository.updateStyleProfile(
      id: custom.id, with: StyleContent(name: "Mine", length: .short))
    #expect(try await repository.activeStyleProfile()?.content.length == .short)
    try await repository.deleteStyleProfile(id: custom.id)
    #expect(try await repository.activeStyleProfile() == nil)
    await #expect(throws: RepositoryError.notFound(id: custom.id)) {
      try await repository.selectStyleProfile(id: custom.id)
    }

    let builtIn = StyleProfile.builtIns[0]
    try await repository.updateStyleProfile(id: builtIn.id, with: StyleContent(name: "x"))
    try await repository.deleteStyleProfile(id: builtIn.id)
    #expect(try await repository.styleProfiles().first == builtIn)
  }

  @Test func contentIsValidated() {
    #expect(throws: RepositoryError.textTooLong(limit: 500)) {
      try StyleContent(name: "a", customInstructions: String(repeating: "a", count: 501))
        .validate()
    }
    #expect(throws: RepositoryError.emptyText) {
      try VocabularyContent(term: " ", language: .english).validate()
    }
    #expect(throws: RepositoryError.textTooLong(limit: 500)) {
      try ContextPresetContent(name: "a", boundedContextText: String(repeating: "a", count: 501))
        .validate()
    }
  }

  @Test func contextPresetsAndVocabulary() async throws {
    let contexts: any ContextPresetRepository = FakeContextPresetRepository()
    #expect(try await contexts.contextPresets().map(\.kind) == ContextPresetKind.builtIns)
    let custom = try await contexts.addContextPreset(ContextPresetContent(name: "Gym"))
    try await contexts.selectContextPreset(id: custom.id)
    #expect(try await contexts.selectedContextPreset() == custom)
    try await contexts.deleteContextPreset(id: custom.id)
    #expect(try await contexts.selectedContextPreset() == nil)

    let vocabulary: any VocabularyRepository = FakeVocabularyRepository()
    let item = try await vocabulary.addVocabulary(
      VocabularyContent(term: "Joao", pronunciationHint: "zho-OWN", language: .english))
    #expect(try await vocabulary.vocabulary(language: .brazilianPortuguese).isEmpty)
    #expect(try await vocabulary.vocabulary(language: nil) == [item])
    try await vocabulary.deleteVocabulary(id: item.id)
    #expect(try await vocabulary.vocabulary(language: nil).isEmpty)
  }

  @Test func editsReachStoredPresetsVocabularyAndPreferences() async throws {
    let contexts: any ContextPresetRepository = FakeContextPresetRepository()
    let builtIn = ContextPreset.builtIns[0]
    try await contexts.updateContextPreset(
      id: builtIn.id, with: ContextPresetContent(name: "x", boundedContextText: "y"))
    #expect(try await contexts.contextPresets().first?.content.boundedContextText == "y")
    try await contexts.deleteContextPreset(id: builtIn.id)
    #expect(try await contexts.contextPresets().first == builtIn)

    let vocabulary: any VocabularyRepository = FakeVocabularyRepository()
    let item = try await vocabulary.addVocabulary(
      VocabularyContent(term: "a", language: .english))
    try await vocabulary.updateVocabulary(
      id: item.id, with: VocabularyContent(term: "b", language: .english))
    #expect(try await vocabulary.vocabulary(language: nil).map(\.content.term) == ["b"])

    let profile: any ProfileRepository = FakeProfileRepository()
    let preferences = CommunicationPreferences(isQuickWitEnabled: true, showsToneHints: false)
    try await profile.setCommunicationPreferences(preferences)
    try await profile.resetPersonalization([.styles])
    #expect(try await profile.communicationPreferences() == preferences)
    try await profile.resetPersonalization([.profile])
    #expect(try await profile.communicationPreferences() == CommunicationPreferences())

    let onboarding: any OnboardingStateStore = FakeOnboardingStateStore()
    let accessibility = AccessibilityPreferences(usesLargeTargets: true)
    try await onboarding.setAccessibilityPreferences(accessibility)
    #expect(try await onboarding.onboardingState().accessibility == accessibility)
  }

  @Test func learnedPreferencesAreEditableAndDeletable() async throws {
    let store: any PersonalizationFeedbackStore = FakePersonalizationFeedbackStore()
    let first = try await store.record(
      FeedbackDraft(kind: .good, text: "one", language: .english))
    let second = try await store.record(
      FeedbackDraft(kind: .bad, text: "two", language: .english))
    #expect(try await store.learnedPreferences().items.map(\.id) == [second.id, first.id])
    try await store.updateLearnedPreference(id: first.id, text: "changed")
    try await store.deleteLearnedPreference(id: second.id)
    #expect(try await store.learnedPreferences().items.map(\.text) == ["changed"])
  }

  @Test func resetRemovesOnlyChosenPersonalizationAndKeepsHistory() async throws {
    let settings = FakeSettingsRepository()
    let history = FakeHistoryRepository(settings: settings)
    try await history.appendHistoryEntry(
      HistoryDraft(text: "kept", language: .english, source: .text))
    let vocabulary = FakeVocabularyRepository()
    let feedback = FakePersonalizationFeedbackStore()
    let profile = FakeProfileRepository(
      vocabulary: vocabulary, feedback: feedback, settings: settings)
    try await settings.setProfileBasics(
      ProfileBasics(displayName: "Sam", primaryLanguage: .brazilianPortuguese))
    try await vocabulary.addVocabulary(VocabularyContent(term: "a", language: .english))
    try await feedback.record(FeedbackDraft(kind: .good, text: "b", language: .english))

    try await profile.resetPersonalization([.feedback])
    #expect(try await feedback.learnedPreferences().isEmpty)
    #expect(try await vocabulary.vocabulary(language: nil).count == 1)

    try await profile.resetAllPersonalization()
    #expect(try await vocabulary.vocabulary(language: nil).isEmpty)
    #expect(
      try await settings.profileBasics()
        == ProfileBasics(displayName: nil, primaryLanguage: .brazilianPortuguese))
    #expect(try await history.allHistoryEntries().map(\.text) == ["kept"])
  }

  @Test func urgentPhrasesNeedNoModelAndFollowLanguage() async throws {
    let provider: any UrgentPhraseProvider = FakeUrgentPhraseProvider()
    for language in LanguageTag.mvpLanguages {
      let phrases = try await provider.urgentPhrases(language: language)
      #expect(!phrases.isEmpty)
      #expect(phrases.allSatisfy { $0.language == language })
      #expect(Set(phrases.map(\.id)).count == phrases.count)
    }
  }

  @Test func onboardingProgressAndCompletion() async throws {
    let store: any OnboardingStateStore = FakeOnboardingStateStore()
    #expect(try await store.onboardingState().nextStep == .privacy)
    try await store.completeOnboardingStep(.privacy)
    #expect(try await store.onboardingState().nextStep == .language)
    try await store.completeOnboarding()
    #expect(try await store.onboardingState().nextStep == nil)
  }

  @Test func requestDefaultsKeepV4BehaviorAndEditsDropHints() throws {
    let request = ExpansionRequest(fragment: "hi", language: .english)
    #expect(request.styleProfile == nil)
    #expect(!request.isUrgent && !request.isQuickWitEnabled)

    let candidate = Candidate(text: "a", toneHint: .playful, isQuickWit: true)
    #expect(candidate.edited(to: "b").toneHint == nil)
    #expect(candidate.edited(to: "b").isQuickWit == nil)
    let legacy =
      #"{"id":"00000000-0000-4000-8000-000000000001","text":"a","#
      + #""isEdited":false,"isUserAuthored":false}"#
    let decoded = try JSONDecoder().decode(Candidate.self, from: Data(legacy.utf8))
    #expect(decoded.toneHint == nil)
  }
}
