import Foundation
import VocalisContracts
import VocalisFeatures

/// In-memory preferences store for the speech-settings tests (V3-T06).
///
/// Records every save so a test can assert that a discrete change persists
/// immediately and that committing an unchanged slider value still writes
/// only when asked.
actor FakeTTSVoicePreferencesStore: TTSVoicePreferencesStore {
  private(set) var stored: TTSVoicePreferences

  private(set) var saveCount = 0

  init(_ stored: TTSVoicePreferences = .defaults) {
    self.stored = stored
  }

  func load() async -> TTSVoicePreferences {
    stored
  }

  func save(_ preferences: TTSVoicePreferences) async {
    stored = preferences
    saveCount += 1
  }
}

/// Settings repository whose reads and writes fail, for the error path of the
/// speech settings (V3-T06).
actor UnreadableSettingsRepository: SettingsRepository {
  nonisolated var origin: ServiceOrigin { .fake }

  private let current: AppSettings

  init(settings: AppSettings = AppSettings.defaults(primaryLanguage: .english)) {
    self.current = settings
  }

  func settings() throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setHistoryEnabled(_ isEnabled: Bool) throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setProfileBasics(_ profile: ProfileBasics) throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }
}
