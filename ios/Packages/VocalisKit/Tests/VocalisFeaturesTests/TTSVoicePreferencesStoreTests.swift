import Foundation
import Testing
import VocalisContracts
import VocalisFeatures

/// Tests of the documented temporary voice/rate/pitch store (V3-T06).
///
/// ``AppSettings`` has no TTS fields yet, so the settings section persists
/// through ``TTSVoicePreferencesStore``; extending the frozen settings
/// contract is an A0 request in the V3-T06 handoff.
@Suite("TTSVoicePreferences")
struct TTSVoicePreferencesTests {
  @Test func defaultsAreValidAndNormal() {
    #expect(TTSVoicePreferences.defaults.isValid)
    #expect(TTSVoicePreferences.defaults.rate == TTSUtterance.normalRate)
    #expect(TTSVoicePreferences.defaults.pitch == TTSUtterance.normalPitch)
    #expect(TTSVoicePreferences.defaults.voiceIdentifier == nil)
  }

  @Test func clampedClampsToFrozenBounds() {
    let clamped = TTSVoicePreferences(voiceIdentifier: "voice", rate: 5, pitch: 0).clamped()
    #expect(clamped.voiceIdentifier == "voice")
    #expect(clamped.rate == TTSUtterance.maximumRate)
    #expect(clamped.pitch == TTSUtterance.minimumPitch)
  }

  @Test func clampedReplacesNonFiniteValuesWithDefaults() {
    let clamped = TTSVoicePreferences(rate: .infinity, pitch: .nan).clamped()
    #expect(clamped.rate == TTSUtterance.normalRate)
    #expect(clamped.pitch == TTSUtterance.normalPitch)
  }

  @Test func isValidRejectsOutOfRangeAndNonFinite() {
    #expect(TTSVoicePreferences(rate: -0.1).isValid == false)
    #expect(TTSVoicePreferences(pitch: 2.1).isValid == false)
    #expect(TTSVoicePreferences(rate: .nan).isValid == false)
    #expect(TTSVoicePreferences(rate: 0.25, pitch: 1.5).isValid)
  }

  @Test func utteranceUsesStoredRateAndPitch() {
    let preferences = TTSVoicePreferences(
      voiceIdentifier: "voice", rate: 0.25, pitch: 1.5)
    let utterance = preferences.utterance(
      text: "Hello", language: .english, voice: nil)
    #expect(utterance.text == "Hello")
    #expect(utterance.language == .english)
    #expect(utterance.voice == nil)
    #expect(utterance.rate == 0.25)
    #expect(utterance.pitch == 1.5)
  }
}

/// Tests of the `UserDefaults`-backed adapter: round trip, corrupt data and
/// clamping (V3-T06, NFR-014).
@Suite("UserDefaultsTTSVoicePreferencesStore")
struct UserDefaultsTTSVoicePreferencesStoreTests {
  private let key = "test.tts.voicePreferences"

  private func makeDefaults() throws -> (defaults: UserDefaults, suite: String) {
    let suite = "VocalisTests.TTSVoicePreferences.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    return (defaults, suite)
  }

  @Test func freshStoreReturnsDefaults() async throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = UserDefaultsTTSVoicePreferencesStore(defaults: defaults, key: key)
    #expect(await store.load() == .defaults)
  }

  @Test func savedPreferencesRoundTrip() async throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = UserDefaultsTTSVoicePreferencesStore(defaults: defaults, key: key)
    let preferences = TTSVoicePreferences(
      voiceIdentifier: "com.test.voice", rate: 0.25, pitch: 1.5)
    await store.save(preferences)
    #expect(await store.load() == preferences)
  }

  @Test func corruptDataFallsBackToDefaults() async throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(Data("not json".utf8), forKey: key)
    let store = UserDefaultsTTSVoicePreferencesStore(defaults: defaults, key: key)
    #expect(await store.load() == .defaults)
  }

  @Test func loadClampsOutOfRangeValues() async throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let raw = #"{"voiceIdentifier":"v","rate":5,"pitch":0.1}"#
    defaults.set(Data(raw.utf8), forKey: key)
    let store = UserDefaultsTTSVoicePreferencesStore(defaults: defaults, key: key)
    let loaded = await store.load()
    #expect(loaded.rate == TTSUtterance.maximumRate)
    #expect(loaded.pitch == TTSUtterance.minimumPitch)
  }

  @Test func saveClampsOutOfRangeValues() async throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = UserDefaultsTTSVoicePreferencesStore(defaults: defaults, key: key)
    await store.save(TTSVoicePreferences(rate: -2, pitch: 9))
    let loaded = await store.load()
    #expect(loaded.rate == TTSUtterance.minimumRate)
    #expect(loaded.pitch == TTSUtterance.maximumPitch)
  }
}
