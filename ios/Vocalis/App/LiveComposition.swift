import Foundation
import SwiftData
import Synchronization
import VocalisAI
import VocalisContracts
import VocalisConversation
import VocalisPersistence
import VocalisSpeech
import VocalisTTS

/// Live wiring: real services from the VocalisKit service targets.
///
/// Must not import `VocalisTestSupport`. V1 wires one `PlaceholderAppService`
/// for the base `AppService` contract. V2-T04 wires the SwiftData-backed
/// repositories from `VocalisPersistence`; when the store cannot be opened the
/// fail-closed placeholders stay, so no caller mistakes a broken store for an
/// empty one.
enum LiveComposition {
  /// Builds the production environment.
  ///
  /// Main-actor bound because the speech engine is `@MainActor`. The
  /// composition root runs from the app's `init` on the main thread.
  @MainActor
  static func makeEnvironment() -> AppEnvironment {
    let baseService = PlaceholderAppService()
    let ttsService = SystemTTSService()
    let ttsVoiceCatalog = SystemVoiceCatalog()
    let assistant = OnDeviceAssistant.system()
    let speechInput = SpeechInputController.onDevice(
      activity: EnergyVAD(), endpointing: { TurnDetector(profile: $0) })
    guard let repository = LiveLocalData.repository else {
      return AppEnvironment(
        runMode: .live,
        services: [baseService],
        phraseRepository: PlaceholderPhraseRepository(),
        historyRepository: PlaceholderHistoryRepository(),
        settingsRepository: PlaceholderSettingsRepository(),
        ttsService: ttsService,
        ttsVoiceCatalog: ttsVoiceCatalog,
        historyRecording: HistoryRecorder(repository: PlaceholderHistoryRepository()),
        expansionService: assistant.expansion,
        guardrailPolicy: RuleBasedGuardrailPolicy(),
        candidateSaving: PlaceholderCandidateSaving(),
        urgentPhraseProvider: SeedUrgentPhraseProvider(),
        conversationRepository: PlaceholderConversationRepository(),
        speechInput: speechInput,
        conversationReader: assistant.reader,
        faithfulnessJudge: assistant.faithfulnessJudge
      )
    }
    return AppEnvironment(
      runMode: .live,
      services: [baseService],
      phraseRepository: repository,
      historyRepository: repository,
      settingsRepository: repository,
      ttsService: ttsService,
      ttsVoiceCatalog: ttsVoiceCatalog,
      historyRecording: HistoryRecorder(repository: repository),
      expansionService: assistant.expansion,
      guardrailPolicy: RuleBasedGuardrailPolicy(),
      candidateSaving: repository,
      urgentPhraseProvider: SeedUrgentPhraseProvider(),
      conversationRepository: repository,
      speechInput: speechInput,
      conversationReader: assistant.reader,
      faithfulnessJudge: assistant.faithfulnessJudge
    )
  }
}

/// The one persistent store of the live app.
///
/// Opened once per process: every live repository is the same actor, so calls
/// serialize and the history switch and history appends share one queue and
/// one store (the V2-T01 contract rule). ``prepare()`` opens it off the main
/// thread after the first frame; the lock makes any other first access wait.
enum LiveLocalData {
  private static let opened = Mutex<Result<SwiftDataRepository, RepositoryError>?>(nil)

  /// Opens the store without blocking the caller's thread.
  static func prepare() async {
    await Task.detached(priority: .userInitiated) { _ = open() }.value
  }

  /// The store repository, or `nil` when the store cannot be opened.
  static var repository: SwiftDataRepository? { try? open().get() }

  /// Why the store did not open, or `nil` when it did.
  static var openFailure: RepositoryError? {
    guard case .failure(let error) = open() else { return nil }
    return error
  }

  /// Deletes the local data and lets the next access open a new store. Only
  /// for a store that did not open, so no container holds the files.
  static func reset() {
    guard openFailure != nil, let storeURL else { return }
    do {
      try LocalDataFiles.deleteAll(forStoreAt: storeURL)
      opened.withLock { $0 = nil }
    } catch {
      Log.persistence.fault("liveStore.resetFailed")
    }
  }

  private static func open() -> Result<SwiftDataRepository, RepositoryError> {
    opened.withLock { cached in
      if let cached { return cached }
      let result = makeRepository()
      cached = result
      return result
    }
  }

  /// Opens the store under Application Support, creating the directory.
  private static func makeRepository() -> Result<SwiftDataRepository, RepositoryError> {
    guard let storeURL else {
      Log.persistence.fault("liveStore.unavailable reason=url")
      return .failure(.storageFailure)
    }
    do throws(RepositoryError) {
      let container = try PersistenceStoreFactory.makeContainer(storeURL: storeURL)
      installSeeds(into: container, storeURL: storeURL)
      let repository = SwiftDataRepository(container: container)
      // A failure leaves the rows as they are; the next launch tries again.
      Task { try? await repository.moveSummariesOutOfStore() }
      return .success(repository)
    } catch {
      Log.persistence.fault("liveStore.unavailable reason=open")
      return .failure(error)
    }
  }

  /// Installs the curated starter bank once (V2-T05), recording progress in
  /// `SeedState.json` next to the store.
  ///
  /// A seed failure never blocks the app: the store stays usable, the fault is
  /// content-free, and the next launch retries idempotently.
  private static func installSeeds(into container: ModelContainer, storeURL: URL) {
    let stateURL = storeURL.deletingLastPathComponent()
      .appending(path: "SeedState.json", directoryHint: .notDirectory)
    do {
      let installer = SeedInstaller(stateStore: SeedStateFile(url: stateURL))
      _ = try installer.installIfNeeded(into: container)
    } catch {
      Log.persistence.fault("seed.unavailable reason=install")
    }
  }

  /// `<Application Support>/Vocalis/Vocalis.store`, or `nil` when the
  /// directory cannot be located or created.
  private static var storeURL: URL? {
    let fileManager = FileManager.default
    guard
      let support = fileManager.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
      ).first
    else {
      return nil
    }
    let directory = support.appending(path: "Vocalis", directoryHint: .isDirectory)
    do {
      try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    } catch {
      return nil
    }
    return directory.appending(path: "Vocalis.store", directoryHint: .notDirectory)
  }
}

/// Stand-in for a service whose live implementation has not landed yet.
///
/// It does nothing and touches no model, network, microphone or storage. Its
/// origin is `.fake` because it is not a real implementation.
struct PlaceholderAppService: AppService {
  var origin: ServiceOrigin { .fake }
}

/// Phrase repository placeholder for a store that cannot be opened.
///
/// Fail-closed: every operation throws ``RepositoryError/storageFailure``
/// instead of returning empty data, so no caller can mistake a broken store
/// for an empty phrase bank or lose writes silently. Touches no storage.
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

/// History repository placeholder for a store that cannot be opened.
/// Fail-closed like `PlaceholderPhraseRepository`; stores nothing.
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

/// Conversation repository placeholder for a store that cannot be opened.
/// Fail-closed like `PlaceholderPhraseRepository`; stores nothing.
struct PlaceholderConversationRepository: ConversationRepository {
  var origin: ServiceOrigin { .fake }

  func conversations() async throws(RepositoryError) -> [Conversation] {
    throw .storageFailure
  }

  func saveConversation(_ conversation: Conversation) async throws(RepositoryError)
    -> ConversationSaveResult
  {
    throw .storageFailure
  }

  func deleteConversation(id: UUID) async throws(RepositoryError) {
    throw .storageFailure
  }
}

/// Settings repository placeholder for a store that cannot be opened.
/// Fail-closed like `PlaceholderPhraseRepository`; stores nothing.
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

/// Candidate-saving placeholder: fails closed when no store is available.
struct PlaceholderCandidateSaving: CandidateSaving {
  var origin: ServiceOrigin { .fake }

  func recordInHistory(_ selection: CandidateSelection) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    throw .storageFailure
  }

  func saveAsPhrase(_ selection: CandidateSelection, isFavorite: Bool) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }
}
