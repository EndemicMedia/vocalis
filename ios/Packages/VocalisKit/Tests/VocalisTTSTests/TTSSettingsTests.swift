import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisTTS

@Suite("TTS settings")
struct TTSSettingsTests {
  @Test func defaultsMatchUtteranceDefaults() {
    #expect(TTSSettings.defaults.voiceIdentifier == nil)
    #expect(TTSSettings.defaults.rate == TTSUtterance.normalRate)
    #expect(TTSSettings.defaults.pitch == TTSUtterance.normalPitch)
  }

  @Test func frozenAppSettingsMapToDefaultsUntilContractExtends() {
    let appSettings = AppSettings.defaults(primaryLanguage: .brazilianPortuguese)

    #expect(TTSSettings(appSettings: appSettings) == .defaults)
  }

  @Test func readerReadsThroughFrozenSettingsRepository() async throws {
    let repository = FakeSettingsRepository()
    let reader = TTSSettingsReader(repository: repository)

    let settings = try await reader.currentSettings()

    #expect(settings == .defaults)
    #expect(await repository.callCount(for: .settingsRead) == 1)
  }

  @Test func readerPropagatesRepositoryErrorUnchanged() async {
    let repository = FakeSettingsRepository()
    await repository.injectError(.storageFailure, for: .settingsRead)
    let reader = TTSSettingsReader(repository: repository)

    do {
      _ = try await reader.currentSettings()
      Issue.record("expected storageFailure")
    } catch {
      #expect(error == .storageFailure)
    }
  }

  @Test func utteranceAppliesVoiceRateAndPitch() throws {
    let settings = TTSSettings(
      voiceIdentifier: TTSFixtures.portugueseStandard.identifier,
      rate: TTSFixtures.slowRate,
      pitch: TTSFixtures.highPitch
    )

    let utterance = settings.utterance(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      voice: TTSFixtures.portugueseStandard
    )

    #expect(utterance.text == TTSFixtures.portuguesePhrase)
    #expect(utterance.language == .brazilianPortuguese)
    #expect(utterance.voice == TTSFixtures.portugueseStandard)
    #expect(utterance.rate == TTSFixtures.slowRate)
    #expect(utterance.pitch == TTSFixtures.highPitch)
    try utterance.validate()
  }

  @Test func availabilityUsesPreferredVoiceIdentifier() async {
    let catalog = TTSFixtures.makeAllVoicesCatalog()
    let settings = TTSSettings(voiceIdentifier: TTSFixtures.portugueseStandard.identifier)

    let availability = await settings.availability(in: catalog, for: .brazilianPortuguese)

    #expect(availability == .available(voice: TTSFixtures.portugueseStandard))
  }

  @Test func availabilityFallsBackWhenPortugueseMissing() async {
    let catalog = TTSFixtures.makeMissingPortugueseCatalog()
    let settings = TTSSettings(voiceIdentifier: TTSFixtures.englishStandard.identifier)

    let availability = await settings.availability(in: catalog, for: .brazilianPortuguese)

    #expect(
      availability
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishStandard))
  }
}
