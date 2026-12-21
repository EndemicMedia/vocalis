import Foundation
import VocalisContracts

/// Live wiring: real services from the VocalisKit service targets.
///
/// Must not import `VocalisTestSupport`. Until a service's live implementation
/// lands, its slot holds a placeholder with no model, network, microphone or
/// storage access. V1 wires one `PlaceholderAppService` for the base
/// `AppService` contract. V2-T02 wires one placeholder per V2 repository
/// (contracts frozen in V2-T01); the real SwiftData-backed implementations
/// replace them in V2-T04, in this file only.
enum LiveComposition {
  /// Builds the production environment.
  static func makeEnvironment() -> AppEnvironment {
    let phraseRepository = PlaceholderPhraseRepository()
    let historyRepository = PlaceholderHistoryRepository()
    let settingsRepository = PlaceholderSettingsRepository()
    return AppEnvironment(
      runMode: .live,
      services: [PlaceholderAppService()],
      phraseRepository: phraseRepository,
      historyRepository: historyRepository,
      settingsRepository: settingsRepository
    )
  }
}

/// Stand-in for a service whose live implementation has not landed yet.
///
/// It does nothing and touches no model, network, microphone or storage. Its
/// origin is `.fake` because it is not a real implementation.
struct PlaceholderAppService: AppService {
  var origin: ServiceOrigin { .fake }
}

/// Phrase repository placeholder until V2-T04.
///
/// Fail-closed: every operation throws ``RepositoryError/storageFailure``
/// instead of returning empty data, so no caller can mistake "not wired yet"
/// for an empty phrase bank or lose writes silently. Touched no storage.
struct PlaceholderPhraseRepository: PhraseRepository {
  var origin: ServiceOrigin { .fake }

  func phrases(matching filter: PhraseFilter) async throws(RepositoryError) -> [PhraseItem] {
    throw .storageFailure
  }

  func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem {
    throw .storageFailure
  }

  func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }

  func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }

  func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion {
    throw .storageFailure
  }

  func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }
}

/// History repository placeholder until V2-T04. Fail-closed like
/// `PlaceholderPhraseRepository`; stores nothing.
struct PlaceholderHistoryRepository: HistoryRepository {
  var origin: ServiceOrigin { .fake }
  var historyRetentionLimit: Int { HistoryEntry.defaultRetentionLimit }

  func historyEntries(matching filter: HistoryFilter) async throws(RepositoryError)
    -> [HistoryEntry]
  {
    throw .storageFailure
  }

  func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    throw .storageFailure
  }

  func deleteHistoryEntry(id: UUID) async throws(RepositoryError) {
    throw .storageFailure
  }

  func clearHistory() async throws(RepositoryError) {
    throw .storageFailure
  }
}

/// Settings repository placeholder until V2-T04. Fail-closed like
/// `PlaceholderPhraseRepository`; stores nothing.
struct PlaceholderSettingsRepository: SettingsRepository {
  var origin: ServiceOrigin { .fake }

  func settings() async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setHistoryEnabled(_ isEnabled: Bool) async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setProfileBasics(_ profile: ProfileBasics) async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }
}
