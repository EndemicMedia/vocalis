import Foundation
import VocalisContracts
import VocalisTestSupport

/// Deterministic V3 fakes and flow harness bound to one shared history store.
struct V3FlowStack {
  let service: FakeTTSService
  let catalog: FakeTTSVoiceCatalog
  let settings: FakeSettingsRepository
  let history: FakeHistoryRepository
  let recording: FakeHistoryRecording
  let harness: V3TTSFlowHarness

  init(
    voices: [TTSVoice] = TTSFixtures.allVoices,
    speechDuration: Duration = .zero,
    settingsSeed: AppSettings = LocalDataFixtures.defaultSettings
  ) {
    let settings = FakeSettingsRepository(settings: settingsSeed)
    let history = FakeHistoryRepository(settings: settings)
    let recording = FakeHistoryRecording(repository: history)
    let catalog = FakeTTSVoiceCatalog(voices: voices)
    let service = FakeTTSService(speechDuration: speechDuration)
    self.service = service
    self.catalog = catalog
    self.settings = settings
    self.history = history
    self.recording = recording
    self.harness = V3TTSFlowHarness(
      ttsService: service,
      voiceCatalog: catalog,
      historyRecording: recording,
      now: { LocalDataFixtures.referenceDate }
    )
  }
}
