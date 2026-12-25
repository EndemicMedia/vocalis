import Foundation
import SwiftData
import VocalisContracts

/// SwiftData-backed implementation of the V2 local data repositories
/// (V2-T04) and the V4 candidate save wiring (V4-T09) over
/// ``VocalisSchemaV3``.
///
/// One actor conforms to ``PhraseRepository``, ``HistoryRepository``,
/// ``SettingsRepository`` and ``CandidateSaving``, so every call on the same
/// instance is serialized and the history switch, history appends, phrase
/// saves and the expansion audit share one store and one queue (the V2-T01
/// contract rule). Pass one instance for all four slots.
///
/// Every mutation opens a fresh `ModelContext` with autosave off, applies all
/// of its changes in memory, and saves exactly once. If anything throws, the
/// context is rolled back and the caller gets a ``RepositoryError``: the store
/// keeps its previous state (NFR-014). No-op writes and reads save nothing.
///
/// Search and list filters run over the local rows in memory, using the
/// contract's ``SearchQuery`` and ``PhraseFilter`` rules, so results match the
/// in-memory fakes exactly. The bank is bounded by the device's own data, so
/// this stays fast without a separate index.
///
/// Undo tokens for phrase deletion live in this actor's memory only: they are
/// single-use and die with the instance, so they never survive a relaunch
/// (FR-068).
public actor SwiftDataRepository: PhraseRepository, HistoryRepository,
  SettingsRepository, CandidateSaving, ConversationRepository
{
  /// Always ``ServiceOrigin/live``: this is the real persistent store.
  public nonisolated var origin: ServiceOrigin { .live }

  /// Most history entries kept; at least 1.
  public nonisolated let historyRetentionLimit: Int

  /// The store this repository reads and writes.
  let container: ModelContainer

  /// Language a fresh install's profile starts with.
  let defaultPrimaryLanguage: LanguageTag

  /// Clock for assigned timestamps. Tests inject a fixed one.
  let now: @Sendable () -> Date

  /// Test seam called right before a mutation's single save. It can count
  /// saves or throw to exercise rollback; production passes `nil`.
  let beforeSave: (@Sendable () throws -> Void)?

  /// Deletions this instance can still undo, by token ID.
  var pendingDeletions: [UUID: PhraseDeletion] = [:]

  /// Preferences of an in-memory store, which has no directory for a file.
  var memoryPreferences = StoredPreferences()

  /// Summaries of an in-memory store.
  var memorySummaries: [UUID: ConversationSummary] = [:]

  /// Opens the repository over `container`.
  ///
  /// - Parameters:
  ///   - container: Store from ``PersistenceStoreFactory``.
  ///   - primaryLanguage: Language of a fresh-install profile; `nil` picks
  ///     the device's preferred language among ``LanguageTag/mvpLanguages``,
  ///     falling back to English.
  ///   - retentionLimit: Most history entries kept; values below 1 become 1.
  public init(
    container: ModelContainer,
    primaryLanguage: LanguageTag? = nil,
    retentionLimit: Int = HistoryEntry.defaultRetentionLimit
  ) {
    self.init(
      container: container,
      primaryLanguage: primaryLanguage ?? Self.devicePrimaryLanguage(),
      retentionLimit: retentionLimit,
      now: { Date() },
      beforeSave: nil
    )
  }

  /// Creates a repository with a test clock and save hook.
  init(
    container: ModelContainer,
    primaryLanguage: LanguageTag? = nil,
    retentionLimit: Int = HistoryEntry.defaultRetentionLimit,
    now: @escaping @Sendable () -> Date,
    beforeSave: (@Sendable () throws -> Void)? = nil
  ) {
    self.container = container
    self.defaultPrimaryLanguage = primaryLanguage ?? Self.devicePrimaryLanguage()
    self.historyRetentionLimit = max(1, retentionLimit)
    self.now = now
    self.beforeSave = beforeSave
  }

  /// First preferred language that is an MVP language, by exact tag or by
  /// its language subtag (`pt` matches `pt-BR`); English otherwise.
  static func devicePrimaryLanguage(
    preferredLanguages: [String] = Locale.preferredLanguages
  ) -> LanguageTag {
    for identifier in preferredLanguages {
      guard let tag = LanguageTag(rawValue: identifier) else {
        continue
      }
      if let exact = LanguageTag.mvpLanguages.first(where: { $0 == tag }) {
        return exact
      }
      let language = tag.rawValue.split(separator: "-").first
      if let byLanguage = LanguageTag.mvpLanguages.first(where: {
        $0.rawValue.split(separator: "-").first == language
      }) {
        return byLanguage
      }
    }
    return .english
  }

  // MARK: - Atomic writes

  /// Runs one mutation in a fresh context and saves at most once.
  ///
  /// `body` applies every change and reports whether anything changed. When
  /// it reports no change, nothing is saved. When it throws, or the save
  /// fails, the context is rolled back and the error is rethrown or mapped to
  /// ``RepositoryError/storageFailure``, so no partial write reaches the
  /// store.
  func mutate<T>(
    _ body: (ModelContext) throws(RepositoryError) -> (value: T, changed: Bool)
  ) throws(RepositoryError) -> T {
    let context = ModelContext(container)
    context.autosaveEnabled = false
    do {
      let result = try body(context)
      guard result.changed else {
        return result.value
      }
      try beforeSave?()
      try context.save()
      return result.value
    } catch {
      context.rollback()
      if let repositoryError = error as? RepositoryError {
        throw repositoryError
      }
      throw .storageFailure
    }
  }

  // MARK: - Store reads

  /// Every phrase row.
  func phraseRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV2.PhraseRecord] {
    do {
      return try context.fetch(FetchDescriptor<VocalisSchemaV2.PhraseRecord>())
    } catch {
      throw .storageFailure
    }
  }

  /// The phrase row with `id`, if any.
  func phraseRecord(
    id: UUID,
    in context: ModelContext
  ) throws(RepositoryError) -> VocalisSchemaV2.PhraseRecord? {
    var descriptor = FetchDescriptor<VocalisSchemaV2.PhraseRecord>(
      predicate: #Predicate { record in record.id == id }
    )
    descriptor.fetchLimit = 1
    do {
      return try context.fetch(descriptor).first
    } catch {
      throw .storageFailure
    }
  }

  /// Contract snapshot of a phrase row.
  func phraseItem(
    from record: VocalisSchemaV2.PhraseRecord
  ) throws(RepositoryError) -> PhraseItem {
    guard let item = record.phraseItem else {
      throw .storeCorrupted
    }
    return item
  }

  /// Every history row.
  func historyRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV3.HistoryRecord] {
    do {
      return try context.fetch(FetchDescriptor<VocalisSchemaV3.HistoryRecord>())
    } catch {
      throw .storageFailure
    }
  }

  /// The history row with `id`, if any.
  func historyRecord(
    id: UUID,
    in context: ModelContext
  ) throws(RepositoryError) -> VocalisSchemaV3.HistoryRecord? {
    var descriptor = FetchDescriptor<VocalisSchemaV3.HistoryRecord>(
      predicate: #Predicate { record in record.id == id }
    )
    descriptor.fetchLimit = 1
    do {
      return try context.fetch(descriptor).first
    } catch {
      throw .storageFailure
    }
  }

  /// Contract snapshot of a history row.
  func historyEntry(
    from record: VocalisSchemaV3.HistoryRecord
  ) throws(RepositoryError) -> HistoryEntry {
    guard let entry = record.historyEntry else {
      throw .storeCorrupted
    }
    return entry
  }

  /// Every settings row. The store keeps at most one.
  func settingsRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV2.SettingsRecord] {
    do {
      return try context.fetch(FetchDescriptor<VocalisSchemaV2.SettingsRecord>())
    } catch {
      throw .storageFailure
    }
  }

  /// The stored settings, or fresh-install defaults when no row exists.
  func currentSettings(
    in context: ModelContext
  ) throws(RepositoryError) -> AppSettings {
    let records = try settingsRecords(in: context)
    guard records.count <= 1 else {
      throw .storeCorrupted
    }
    guard let record = records.first else {
      return AppSettings.defaults(primaryLanguage: defaultPrimaryLanguage)
    }
    guard let settings = record.appSettings else {
      throw .storeCorrupted
    }
    return settings
  }

  /// Whether history recording is on; on by default on a fresh install.
  ///
  /// Reads through ``currentSettings`` so a damaged settings row is rejected
  /// consistently with `settings()` instead of being partially readable.
  func isHistoryEnabled(in context: ModelContext) throws(RepositoryError) -> Bool {
    try currentSettings(in: context).isHistoryEnabled
  }

  /// Writes `settings` into the singleton row, inserting it when missing.
  func store(_ settings: AppSettings, in context: ModelContext) throws(RepositoryError) {
    let records = try settingsRecords(in: context)
    guard records.count <= 1 else {
      throw .storeCorrupted
    }
    guard let record = records.first else {
      context.insert(VocalisSchemaV2.SettingsRecord(settings: settings))
      return
    }
    record.isHistoryEnabled = settings.isHistoryEnabled
    record.displayName = settings.profile.displayName
    record.primaryLanguageRaw = settings.profile.primaryLanguage.rawValue
  }
}
