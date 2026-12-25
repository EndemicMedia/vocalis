#if DEBUG
  import Foundation
  import VocalisContracts

  /// One locale's worth of synthetic personalization data (V5-T10).
  public struct PersonalizationLocaleFixture: Hashable, Sendable, Codable {
    public let language: LanguageTag
    public let displayName: String
    public let style: StyleContent
    public let context: ContextPresetContent
    public let vocabulary: [VocabularyContent]
    public let feedback: [FeedbackDraft]
    /// Typed on Communicate in the E2E-05 and E2E-05c flows.
    public let fragment: String
    /// Saved to the phrase bank, then spoken, in the E2E-05c flow.
    public let phrase: String
  }

  /// The fakes of one seeded test world. All are in-memory.
  public struct PersonalizationTestServices: Sendable {
    public let settings: FakeSettingsRepository
    public let history: FakeHistoryRepository
    public let profile: FakeProfileRepository
    public let contextPresets: FakeContextPresetRepository
    public let vocabulary: FakeVocabularyRepository
    public let feedback: FakePersonalizationFeedbackStore
    public let urgentPhrases: FakeUrgentPhraseProvider
    public let onboarding: FakeOnboardingStateStore
  }

  /// Deterministic en and pt-BR personalization fixtures. Synthetic values only
  /// (NFR-023). The JSON mirror is
  /// `TestFixtures/personalization/personalization-fixtures.json`.
  public enum PersonalizationFixtures {
    public static let english = PersonalizationLocaleFixture(
      language: .english,
      displayName: "Alex Test",
      style: StyleContent(
        name: "Brief and kind", tone: .warm, length: .short, formality: .informal,
        customInstructions: "Use short sentences."),
      context: ContextPresetContent(
        name: "Art class", boundedContextText: "Painting with a small group.",
        language: .english),
      vocabulary: [
        VocabularyContent(
          term: "Siobhan", pronunciationHint: "shi-VAWN", category: "people",
          language: .english),
        VocabularyContent(term: "gouache", pronunciationHint: "gwahsh", language: .english),
      ],
      feedback: [
        FeedbackDraft(kind: .good, text: "Could I have the blue paint?", language: .english),
        FeedbackDraft(kind: .bad, text: "Give me paint.", language: .english),
      ],
      fragment: "want blue paint",
      phrase: "I would like the blue paint, please.")

    public static let brazilianPortuguese = PersonalizationLocaleFixture(
      language: .brazilianPortuguese,
      displayName: "Alex Teste",
      style: StyleContent(
        name: "Curto e gentil", tone: .warm, length: .short, formality: .informal,
        customInstructions: "Use frases curtas."),
      context: ContextPresetContent(
        name: "Aula de pintura", boundedContextText: "Pintando com um grupo pequeno.",
        language: .brazilianPortuguese),
      vocabulary: [
        VocabularyContent(
          term: "Thaís", pronunciationHint: "ta-ÍS", category: "pessoas",
          language: .brazilianPortuguese),
        VocabularyContent(
          term: "guache", pronunciationHint: "GUA-xe", language: .brazilianPortuguese),
      ],
      feedback: [
        FeedbackDraft(
          kind: .good, text: "Pode me dar a tinta azul?", language: .brazilianPortuguese),
        FeedbackDraft(kind: .bad, text: "Me dá tinta.", language: .brazilianPortuguese),
      ],
      fragment: "quero tinta azul",
      phrase: "Eu gostaria da tinta azul, por favor.")

    /// In ``LanguageTag/mvpLanguages`` order.
    public static let locales = [english, brazilianPortuguese]

    public static func locale(_ language: LanguageTag) -> PersonalizationLocaleFixture? {
      locales.first { $0.language == language }
    }

    /// Fresh fakes holding `fixture`: its custom style and context preset are
    /// added and selected, vocabulary and feedback are stored in fixture order.
    /// History starts empty. Pass `onboarded: false` for a first run.
    public static func makeServices(
      for fixture: PersonalizationLocaleFixture,
      onboarded: Bool = true
    ) async throws -> PersonalizationTestServices {
      let settings = FakeSettingsRepository()
      let contextPresets = FakeContextPresetRepository()
      let vocabulary = FakeVocabularyRepository()
      let feedback = FakePersonalizationFeedbackStore()
      let profile = FakeProfileRepository(
        contextPresets: contextPresets, vocabulary: vocabulary, feedback: feedback,
        settings: settings)

      try await settings.setProfileBasics(
        ProfileBasics(displayName: fixture.displayName, primaryLanguage: fixture.language))
      let style = try await profile.addStyleProfile(fixture.style)
      try await profile.selectStyleProfile(id: style.id)
      let context = try await contextPresets.addContextPreset(fixture.context)
      try await contextPresets.selectContextPreset(id: context.id)
      for entry in fixture.vocabulary {
        try await vocabulary.addVocabulary(entry)
      }
      for draft in fixture.feedback {
        try await feedback.record(draft)
      }

      return PersonalizationTestServices(
        settings: settings,
        history: FakeHistoryRepository(settings: settings),
        profile: profile,
        contextPresets: contextPresets,
        vocabulary: vocabulary,
        feedback: feedback,
        urgentPhrases: FakeUrgentPhraseProvider(),
        onboarding: FakeOnboardingStateStore(
          state: onboarded ? FakeOnboardingStateStore.completed : OnboardingState()))
    }
  }
#endif
