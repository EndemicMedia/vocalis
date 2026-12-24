import VocalisContracts

/// Speaks with the voice, rate and pitch saved in Settings.
///
/// The saved choices are read for every utterance, so a change in Settings
/// applies to the next sentence without a restart. A saved voice that is not
/// installed for the language leaves the utterance's own voice.
public struct SavedVoiceTTSService: TTSService {
  private let base: any TTSService
  private let preferences: any TTSVoicePreferencesStore
  private let voices: any TTSVoiceCatalog
  public var origin: ServiceOrigin { base.origin }

  public init(
    base: any TTSService, preferences: any TTSVoicePreferencesStore, voices: any TTSVoiceCatalog
  ) {
    self.base = base
    self.preferences = preferences
    self.voices = voices
  }

  public var speakingState: TTSSpeakingState {
    get async { await base.speakingState }
  }

  public func speak(_ utterance: TTSUtterance) async throws(TTSError) {
    try await base.speak(await applyingSavedVoice(to: utterance))
  }

  public func stop() async {
    await base.stop()
  }

  public func replay() async throws(TTSError) {
    try await base.replay()
  }

  private func applyingSavedVoice(to utterance: TTSUtterance) async -> TTSUtterance {
    let saved = await preferences.load()
    var result = utterance
    result.rate = saved.rate
    result.pitch = saved.pitch
    if let identifier = saved.voiceIdentifier {
      let availability = await voices.availability(
        for: utterance.language, preferredIdentifier: identifier)
      if availability.voice?.identifier == identifier { result.voice = availability.voice }
    }
    return result
  }
}
