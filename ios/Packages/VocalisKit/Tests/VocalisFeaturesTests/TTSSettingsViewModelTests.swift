import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// View-model tests of the speech section in settings (V3-T06). Voices come
/// from ``FakeTTSVoiceCatalog``, speech from ``FakeTTSService``, stored app
/// settings from ``FakeSettingsRepository`` and the temporary voice/rate/pitch
/// store from ``FakeTTSVoicePreferencesStore``, so everything runs against the
/// frozen protocols (NFR-043, NFR-044).
@Suite("TTSSettingsViewModel")
@MainActor
struct TTSSettingsViewModelTests {
  private func makeViewModel(
    voices: [TTSVoice] = TTSFixtures.allVoices,
    stored: TTSVoicePreferences = .defaults,
    primaryLanguage: LanguageTag = .english,
    ttsService: FakeTTSService? = nil,
    settingsRepository: (any SettingsRepository)? = nil
  ) -> (TTSSettingsViewModel, FakeTTSVoicePreferencesStore) {
    let store = FakeTTSVoicePreferencesStore(stored)
    let repository =
      settingsRepository
      ?? FakeSettingsRepository(
        settings: AppSettings.defaults(primaryLanguage: primaryLanguage))
    let viewModel = TTSSettingsViewModel(
      voiceCatalog: FakeTTSVoiceCatalog(voices: voices),
      ttsService: ttsService,
      settingsRepository: repository,
      preferencesStore: store
    )
    return (viewModel, store)
  }

  // MARK: Loading

  @Test func loadGroupsVoicesByLanguageInCatalogOrder() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    #expect(viewModel.hasLoaded)
    #expect(viewModel.voiceGroups.map(\.language) == [.english, .brazilianPortuguese])
    #expect(viewModel.voiceGroups.first?.voices == TTSFixtures.englishOnlyVoices)
    #expect(viewModel.voiceGroups.last?.voices == TTSFixtures.portugueseOnlyVoices)
  }

  @Test func loadReadsStoredPreferencesAndPrimaryLanguage() async {
    let stored = TTSVoicePreferences(
      voiceIdentifier: TTSFixtures.englishEnhanced.identifier,
      rate: TTSFixtures.slowRate,
      pitch: TTSFixtures.highPitch
    )
    let (viewModel, _) = makeViewModel(
      stored: stored, primaryLanguage: .brazilianPortuguese)
    await viewModel.load()
    #expect(viewModel.selectedVoiceIdentifier == TTSFixtures.englishEnhanced.identifier)
    #expect(viewModel.rate == TTSFixtures.slowRate)
    #expect(viewModel.pitch == TTSFixtures.highPitch)
    #expect(viewModel.primaryLanguage == .brazilianPortuguese)
    #expect(viewModel.settingsError == nil)
  }

  @Test func loadDropsStoredVoiceThatIsNoLongerInstalled() async {
    let (viewModel, _) = makeViewModel(
      stored: TTSVoicePreferences(voiceIdentifier: "com.test.tts.gone"))
    await viewModel.load()
    #expect(viewModel.selectedVoiceIdentifier == nil)
    #expect(viewModel.selectedVoice == nil)
  }

  @Test func loadKeepsWorkingWhenSettingsRepositoryFails() async {
    let (viewModel, _) = makeViewModel(
      settingsRepository: UnreadableSettingsRepository())
    await viewModel.load()
    #expect(viewModel.settingsError == .storageFailure)
    #expect(viewModel.hasLoaded)
    #expect(!viewModel.isLoading)
    #expect(viewModel.voiceGroups.count == 2)
    #expect(viewModel.primaryLanguage == .english)
  }

  // MARK: Rate and pitch bounds

  @Test func rateIsClampedToFrozenBounds() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    viewModel.updateRate(-1)
    #expect(viewModel.rate == TTSUtterance.minimumRate)
    viewModel.updateRate(2)
    #expect(viewModel.rate == TTSUtterance.maximumRate)
    viewModel.updateRate(.nan)
    #expect(viewModel.rate == TTSUtterance.normalRate)
    viewModel.updateRate(TTSFixtures.slowRate)
    #expect(viewModel.rate == TTSFixtures.slowRate)
  }

  @Test func pitchIsClampedToFrozenBounds() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    viewModel.updatePitch(0.1)
    #expect(viewModel.pitch == TTSUtterance.minimumPitch)
    viewModel.updatePitch(3)
    #expect(viewModel.pitch == TTSUtterance.maximumPitch)
    viewModel.updatePitch(.infinity)
    #expect(viewModel.pitch == TTSUtterance.normalPitch)
    viewModel.updatePitch(TTSFixtures.highPitch)
    #expect(viewModel.pitch == TTSFixtures.highPitch)
  }

  // MARK: Persistence

  @Test func commitPersistsRatePitchAndSelectedVoice() async {
    let (viewModel, store) = makeViewModel()
    await viewModel.load()
    await viewModel.selectVoice(TTSFixtures.portugueseStandard.identifier)
    viewModel.updateRate(0.8)
    viewModel.updatePitch(1.2)
    await viewModel.commitPreferences()
    let saved = await store.stored
    #expect(
      saved
        == TTSVoicePreferences(
          voiceIdentifier: TTSFixtures.portugueseStandard.identifier,
          rate: 0.8,
          pitch: 1.2))
  }

  @Test func selectingVoicePersistsImmediately() async {
    let (viewModel, store) = makeViewModel()
    await viewModel.load()
    await viewModel.selectVoice(TTSFixtures.englishPremium.identifier)
    #expect(await store.stored.voiceIdentifier == TTSFixtures.englishPremium.identifier)
    #expect(await store.saveCount == 1)
    await viewModel.selectVoice(TTSFixtures.englishPremium.identifier)
    #expect(await store.saveCount == 1)
  }

  @Test func uninstalledVoiceSelectsAutomatic() async {
    let (viewModel, store) = makeViewModel()
    await viewModel.load()
    await viewModel.selectVoice("com.test.tts.gone")
    #expect(viewModel.selectedVoiceIdentifier == nil)
    #expect(await store.stored.voiceIdentifier == nil)
  }

  @Test func preferencesSurviveRelaunchThroughTheStore() async {
    let store = FakeTTSVoicePreferencesStore()
    let catalog = FakeTTSVoiceCatalog(voices: TTSFixtures.allVoices)
    let repository = FakeSettingsRepository()
    let first = TTSSettingsViewModel(
      voiceCatalog: catalog, settingsRepository: repository, preferencesStore: store)
    await first.load()
    first.updateRate(TTSFixtures.fastRate)
    first.updatePitch(TTSFixtures.lowPitch)
    await first.selectVoice(TTSFixtures.portugueseStandard.identifier)
    await first.commitPreferences()

    let relaunched = TTSSettingsViewModel(
      voiceCatalog: catalog, settingsRepository: repository, preferencesStore: store)
    await relaunched.load()
    #expect(relaunched.rate == TTSFixtures.fastRate)
    #expect(relaunched.pitch == TTSFixtures.lowPitch)
    #expect(relaunched.selectedVoiceIdentifier == TTSFixtures.portugueseStandard.identifier)
  }

  // MARK: pt-BR availability

  @Test func missingPortugueseVoiceShowsFallbackNotice() async {
    let (viewModel, _) = makeViewModel(voices: TTSFixtures.englishOnlyVoices)
    await viewModel.load()
    #expect(viewModel.showsPortugueseUnavailableNotice)
    #expect(viewModel.brazilianPortugueseFallbackVoiceName == TTSFixtures.englishPremium.name)
    #expect(viewModel.brazilianPortugueseAvailability?.isAvailable == false)
  }

  @Test func installedPortugueseVoiceHidesNotice() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    #expect(!viewModel.showsPortugueseUnavailableNotice)
    #expect(viewModel.brazilianPortugueseFallbackVoiceName == nil)
  }

  @Test func noVoicesShowsNoVoiceStateAndNoFallback() async {
    let (viewModel, _) = makeViewModel(voices: TTSFixtures.emptyVoices)
    await viewModel.load()
    #expect(!viewModel.hasAnyVoice)
    #expect(viewModel.showsPortugueseUnavailableNotice)
    #expect(viewModel.brazilianPortugueseFallbackVoiceName == nil)
  }

  // MARK: Preview

  @Test func previewSpeaksWithCurrentVoiceRateAndPitch() async {
    let tts = FakeTTSService()
    let stored = TTSVoicePreferences(
      voiceIdentifier: TTSFixtures.englishEnhanced.identifier,
      rate: TTSFixtures.slowRate,
      pitch: TTSFixtures.highPitch
    )
    let (viewModel, _) = makeViewModel(stored: stored, ttsService: tts)
    await viewModel.load()
    #expect(viewModel.canPreview)
    await viewModel.preview(text: "Sample")
    let expected = TTSUtterance(
      text: "Sample",
      language: .english,
      voice: TTSFixtures.englishEnhanced,
      rate: TTSFixtures.slowRate,
      pitch: TTSFixtures.highPitch
    )
    #expect(await tts.events == [.speak(expected)])
    #expect(!viewModel.isPreviewing)
    #expect(viewModel.previewError == nil)
  }

  @Test func previewUsesPrimaryLanguageWhenNoVoiceIsSelected() async {
    let tts = FakeTTSService()
    let (viewModel, _) = makeViewModel(
      primaryLanguage: .brazilianPortuguese, ttsService: tts)
    await viewModel.load()
    #expect(viewModel.previewLanguage == .brazilianPortuguese)
    await viewModel.preview(text: "Amostra")
    #expect(await tts.lastUtterance?.language == .brazilianPortuguese)
    #expect(await tts.lastUtterance?.voice == TTSFixtures.portuguesePremium)
  }

  @Test func previewWithoutInjectedServiceIsUnavailable() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    #expect(!viewModel.canPreview)
    await viewModel.preview(text: "Sample")
    #expect(!viewModel.isPreviewing)
    #expect(viewModel.previewError == nil)
  }

  @Test func previewFailureIsReportedContentFree() async {
    let tts = FakeTTSService(speakFailure: .synthesisFailed)
    let (viewModel, _) = makeViewModel(ttsService: tts)
    await viewModel.load()
    await viewModel.preview(text: "Sample")
    #expect(viewModel.previewError == .synthesisFailed)
    #expect(!viewModel.isPreviewing)
    #expect(viewModel.previewError?.code == "synthesis-failed")
  }

  @Test func stopPreviewStopsPlayback() async {
    let tts = FakeTTSService(speechDuration: .seconds(60))
    let (viewModel, _) = makeViewModel(ttsService: tts)
    await viewModel.load()
    let preview = Task { await viewModel.preview(text: "Sample") }
    await tts.waitUntilSpeaking()
    #expect(viewModel.isPreviewing)
    await viewModel.stopPreview()
    await preview.value
    #expect(!viewModel.isPreviewing)
    let events = await tts.events
    #expect(events.contains(.stop))
    #expect(await tts.speakingState == .idle)
  }
}
