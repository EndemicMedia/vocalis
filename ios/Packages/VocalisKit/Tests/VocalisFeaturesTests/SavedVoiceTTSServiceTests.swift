import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

@Suite("Saved voice speech")
struct SavedVoiceTTSServiceTests {
  private func speak(
    _ utterance: TTSUtterance, saved: TTSVoicePreferences
  ) async throws -> TTSUtterance {
    let base = FakeTTSService()
    let service = SavedVoiceTTSService(
      base: base, preferences: FakeTTSVoicePreferencesStore(saved),
      voices: FakeTTSVoiceCatalog(voices: TTSFixtures.allVoices))
    try await service.speak(utterance)
    return try #require(await base.lastUtterance)
  }

  @Test func theSavedVoiceAndRateAreUsed() async throws {
    let saved = TTSVoicePreferences(
      voiceIdentifier: TTSFixtures.englishEnhanced.identifier, rate: 0.3, pitch: 1.2)
    let spoken = try await speak(TTSFixtures.englishUtterance, saved: saved)
    #expect(spoken.voice == TTSFixtures.englishEnhanced)
    #expect(spoken.rate == 0.3)
    #expect(spoken.pitch == 1.2)
    #expect(spoken.text == TTSFixtures.englishUtterance.text)
  }

  @Test func withoutASavedVoiceTheUtterancesOwnVoiceStays() async throws {
    var utterance = TTSFixtures.englishUtterance
    utterance.voice = TTSFixtures.englishStandard
    let spoken = try await speak(utterance, saved: TTSVoicePreferences(rate: 0.7))
    #expect(spoken.voice == TTSFixtures.englishStandard)
    #expect(spoken.rate == 0.7)
  }

  @Test func aSavedVoiceOfAnotherLanguageIsNotUsed() async throws {
    let saved = TTSVoicePreferences(voiceIdentifier: TTSFixtures.portuguesePremium.identifier)
    let spoken = try await speak(TTSFixtures.englishUtterance, saved: saved)
    #expect(spoken.voice != TTSFixtures.portuguesePremium)
  }

  @Test func aChangeInSettingsAppliesToTheNextSentence() async throws {
    let base = FakeTTSService()
    let store = FakeTTSVoicePreferencesStore(TTSVoicePreferences(rate: 0.2))
    let service = SavedVoiceTTSService(
      base: base, preferences: store, voices: FakeTTSVoiceCatalog(voices: TTSFixtures.allVoices))
    try await service.speak(TTSFixtures.englishUtterance)
    await store.save(TTSVoicePreferences(rate: 0.9))
    try await service.speak(TTSFixtures.englishUtterance)
    let rates = await base.events.compactMap {
      if case .speak(let utterance) = $0 { utterance.rate } else { nil }
    }
    #expect(rates == [0.2, 0.9])
  }
}
