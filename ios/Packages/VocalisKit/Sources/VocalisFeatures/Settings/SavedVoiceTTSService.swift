import Synchronization
import VocalisContracts

/// Speaks with the voice, rate and pitch saved in Settings.
///
/// The saved choices are read for every utterance, so a change in Settings
/// applies to the next sentence without a restart. A saved voice that is not
/// installed for the language leaves the utterance's own voice.
///
/// Looking up the saved voice takes a moment. A Stop that arrives in that
/// moment still stops the sentence: it is not started afterwards.
public struct SavedVoiceTTSService: TTSService {
  private let base: any TTSService
  private let stops = StopCount()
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
    let stopsBefore = stops.count
    let withSavedVoice = await applyingSavedVoice(to: utterance)
    guard stops.count == stopsBefore else { return }
    try await base.speak(withSavedVoice)
  }

  public func stop() async {
    stops.increment()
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

/// How many times Stop was called.
private final class StopCount: Sendable {
  private let value = Mutex(0)

  var count: Int { value.withLock { $0 } }

  func increment() { value.withLock { $0 += 1 } }
}
