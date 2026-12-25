#if DEBUG
  import VocalisContracts
  import VocalisTestSupport

  /// Test wiring: deterministic fakes from `VocalisTestSupport` only.
  ///
  /// Selected by `--vocalis-test-mode` or `UITEST_MODE=1`. This is the only app
  /// file that imports `VocalisTestSupport`. Each service slot added by a
  /// contract freeze ticket gets its fake here; V2-T02 wires the three V2
  /// repository fakes frozen in V2-T01.
  enum TestComposition {
    /// Builds the environment UI tests run against.
    ///
    /// The history fake shares the injected settings fake, so toggling the
    /// history switch through `settingsRepository` is exactly what the history
    /// fake reads on its next append (the V2-T01 contract rule).
    static func makeEnvironment() -> AppEnvironment {
      let talk = UITestTalkConfiguration.current
      // Answered, like first run, so existing UI flows never stop at the question.
      let settingsRepository = FakeSettingsRepository(
        conversation: ConversationSettings(
          answeringStyle: talk.answeringStyle, readingLevel: .standard),
        firstRun: talk.showsFirstRun ? FirstRunProgress() : .finished)
      let historyRepository = FakeHistoryRepository(settings: settingsRepository)
      let phraseRepository = FakePhraseRepository()
      let ttsConfiguration = UITestTTSConfiguration.current
      let ttsService = ttsConfiguration.makeTTSService()
      let ttsVoiceCatalog = ttsConfiguration.makeVoiceCatalog()
      let historyRecording = FakeHistoryRecording(repository: historyRepository)
      let expansionConfiguration = UITestExpansionConfiguration.current
      let expansionService = expansionConfiguration.makeExpansionService()
      let candidateSaving = FakeCandidateSaving(
        historyRecording: historyRecording,
        phraseRepository: phraseRepository
      )
      let messageConfiguration = UITestMessageConfiguration.current
      let contextPresets = FakeContextPresetRepository()
      let vocabulary = FakeVocabularyRepository()
      let feedback = FakePersonalizationFeedbackStore()
      let profileRepository = FakeProfileRepository(
        contextPresets: contextPresets,
        vocabulary: vocabulary,
        feedback: feedback,
        settings: settingsRepository
      )
      return AppEnvironment(
        runMode: .test,
        services: [FakeAppService()],
        phraseRepository: phraseRepository,
        historyRepository: historyRepository,
        settingsRepository: settingsRepository,
        ttsService: ttsService,
        ttsVoiceCatalog: ttsVoiceCatalog,
        historyRecording: historyRecording,
        expansionService: expansionService,
        guardrailPolicy: FakeGuardrailPolicy(),
        candidateSaving: candidateSaving,
        profileRepository: profileRepository,
        contextPresetRepository: contextPresets,
        vocabularyRepository: vocabulary,
        feedbackStore: feedback,
        urgentPhraseProvider: FakeUrgentPhraseProvider(),
        // Completed, so existing UI flows never start in onboarding.
        onboardingStateStore: FakeOnboardingStateStore(state: FakeOnboardingStateStore.completed),
        conversationRepository: historyRepository,
        speechInput: UITestSpeechConfiguration.current.makeSpeechInput(
          answers: [FakeSpeechInput.result("I need some water")], alsoHeard: talk.heardLines),
        conversationReader: messageConfiguration.makeReader(readingWithoutMessage: talk.reading),
        faithfulnessJudge: UITestJudgeConfiguration.current.makeJudge(),
        pastedMessageStandIn: messageConfiguration.pastedMessage
      )
    }
  }
#endif
