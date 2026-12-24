import Foundation
import VocalisContracts

/// The settings that are not columns of the settings row: conversation
/// choices, personalization basics and first-run progress. A JSON file next to
/// the store, so adding a choice needs no schema migration.
struct StoredPreferences: Codable, Equatable, Sendable {
  var conversation = ConversationSettings()
  var personalization = PersonalizationBasics()
  var firstRun = FirstRunProgress()

  init() {}

  /// Missing sections read as their defaults; a damaged one throws.
  init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    conversation =
      try values.decodeIfPresent(ConversationSettings.self, forKey: .conversation)
      ?? ConversationSettings()
    personalization =
      try values.decodeIfPresent(PersonalizationBasics.self, forKey: .personalization)
      ?? PersonalizationBasics()
    firstRun =
      try values.decodeIfPresent(FirstRunProgress.self, forKey: .firstRun) ?? FirstRunProgress()
  }
}

/// Atomic reads and writes of ``StoredPreferences``.
struct PreferencesFile {
  let url: URL

  /// Defaults when the file does not exist.
  ///
  /// - Throws: ``RepositoryError/storeCorrupted`` for a file that cannot be
  ///   read; it is left as it is.
  func load() throws(RepositoryError) -> StoredPreferences {
    guard FileManager.default.fileExists(atPath: url.path) else {
      return StoredPreferences()
    }
    do {
      return try JSONDecoder().decode(StoredPreferences.self, from: Data(contentsOf: url))
    } catch {
      throw .storeCorrupted
    }
  }

  func save(_ preferences: StoredPreferences) throws(RepositoryError) {
    do {
      let data = try JSONEncoder().encode(preferences)
      #if os(iOS)
        try data.write(
          to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      #else
        try data.write(to: url, options: .atomic)
      #endif
    } catch {
      throw .storageFailure
    }
  }
}
