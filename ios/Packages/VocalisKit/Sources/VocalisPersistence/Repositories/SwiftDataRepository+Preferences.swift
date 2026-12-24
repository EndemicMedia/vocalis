import Foundation
import SwiftData
import VocalisContracts

// MARK: - SettingsRepository: preferences

extension SwiftDataRepository {
  public func conversationSettings() throws(RepositoryError) -> ConversationSettings {
    var conversation = try storedPreferences().conversation
    conversation.isHistoryEnabled = try settings().isHistoryEnabled
    return conversation
  }

  public func setConversationSettings(
    _ settings: ConversationSettings
  ) throws(RepositoryError) {
    var preferences = try storedPreferences()
    var updated = settings
    updated.isHistoryEnabled = preferences.conversation.isHistoryEnabled
    preferences.conversation = updated
    try storePreferences(preferences)
  }

  public func personalizationBasics() throws(RepositoryError) -> PersonalizationBasics {
    try storedPreferences().personalization
  }

  public func setPersonalizationBasics(
    _ basics: PersonalizationBasics
  ) throws(RepositoryError) {
    try basics.validate()
    var preferences = try storedPreferences()
    preferences.personalization = basics
    try storePreferences(preferences)
  }

  public func firstRunProgress() throws(RepositoryError) -> FirstRunProgress {
    try storedPreferences().firstRun
  }

  public func setFirstRunProgress(_ progress: FirstRunProgress) throws(RepositoryError) {
    var preferences = try storedPreferences()
    preferences.firstRun = progress
    try storePreferences(preferences)
  }

  private var preferencesFile: PreferencesFile? {
    guard let configuration = container.configurations.first,
      !configuration.isStoredInMemoryOnly
    else { return nil }
    return PreferencesFile(url: LocalDataFiles.preferencesURL(forStoreAt: configuration.url))
  }

  private func storedPreferences() throws(RepositoryError) -> StoredPreferences {
    guard let preferencesFile else { return memoryPreferences }
    return try preferencesFile.load()
  }

  /// Writes nothing when nothing changed.
  private func storePreferences(_ preferences: StoredPreferences) throws(RepositoryError) {
    guard try storedPreferences() != preferences else { return }
    guard let preferencesFile else {
      memoryPreferences = preferences
      return
    }
    try preferencesFile.save(preferences)
  }
}
