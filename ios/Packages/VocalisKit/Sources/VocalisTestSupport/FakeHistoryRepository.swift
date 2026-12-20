import Foundation
import VocalisContracts

/// In-memory fake for the ``HistoryRepository`` contract.
///
/// Reads ``AppSettings/isHistoryEnabled`` from `settings` on every append,
/// as the contract requires, so a test toggles history through the same
/// ``SettingsRepository`` it injects. Deterministic: IDs come from
/// ``LocalDataFixtures/historyID(_:)`` counting from 1, and the clock starts
/// at `startDate` and moves forward by `timeStep` per recorded entry.
///
/// An append suspends while it reads the settings actor, so the fake
/// serializes calls only as far as actor isolation does; tests drive it
/// sequentially.
///
/// Scriptable delays and error injection are A4 additions (V2-T10).
public actor FakeHistoryRepository: HistoryRepository {
  /// Always ``ServiceOrigin/fake``.
  public nonisolated var origin: ServiceOrigin { .fake }

  /// Most entries kept; at least 1.
  public nonisolated let historyRetentionLimit: Int

  private let settingsRepository: any SettingsRepository
  private var storage: [HistoryEntry]
  private var now: Date
  private let timeStep: TimeInterval
  private var entryCounter: UInt64 = 0

  /// Number of appends refused because history was off. Nothing else about
  /// them is kept: not their text, not their count per text.
  public private(set) var disabledAppendCount = 0

  /// Creates the fake.
  ///
  /// - Parameters:
  ///   - settings: Source of the history switch; a fresh
  ///     ``FakeSettingsRepository`` (history on) by default.
  ///   - entries: Entries already recorded.
  ///   - retentionLimit: Most entries kept; values below 1 become 1.
  public init(
    settings: any SettingsRepository = FakeSettingsRepository(),
    entries: [HistoryEntry] = [],
    retentionLimit: Int = HistoryEntry.defaultRetentionLimit,
    startDate: Date = LocalDataFixtures.referenceDate,
    timeStep: TimeInterval = 1
  ) {
    self.settingsRepository = settings
    self.historyRetentionLimit = max(1, retentionLimit)
    self.storage = entries
    self.now = startDate
    self.timeStep = timeStep
  }

  /// Every stored entry, newest first, for store inspection in tests.
  public func storedEntries() -> [HistoryEntry] {
    storage.sorted(by: HistoryEntry.precedesInList)
  }

  /// Every stored utterance text, newest first. The disabled-mode
  /// no-text check inspects this.
  public func storedTexts() -> [String] {
    storedEntries().map(\.text)
  }

  public func historyEntries(matching filter: HistoryFilter) throws(RepositoryError)
    -> [HistoryEntry]
  {
    storedEntries().filter(filter.includes)
  }

  @discardableResult
  public func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    try draft.validate()
    guard try await settingsRepository.isHistoryEnabled() else {
      disabledAppendCount += 1
      return .historyDisabled
    }
    entryCounter += 1
    let entry = HistoryEntry(
      id: LocalDataFixtures.historyID(entryCounter),
      text: draft.text,
      language: draft.language,
      source: draft.source,
      createdAt: now
    )
    now = now.addingTimeInterval(timeStep)
    storage = Array(
      ([entry] + storage).sorted(by: HistoryEntry.precedesInList)
        .prefix(historyRetentionLimit))
    return .recorded(entry)
  }

  public func deleteHistoryEntry(id: UUID) throws(RepositoryError) {
    guard let index = storage.firstIndex(where: { $0.id == id }) else {
      throw .notFound(id: id)
    }
    storage.remove(at: index)
  }

  public func clearHistory() throws(RepositoryError) {
    storage.removeAll()
  }
}
