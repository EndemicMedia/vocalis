import Foundation
import VocalisContracts
import VocalisTestSupport

/// Deterministic history entries for the V2-T09 tests.
enum HistoryEntryFixtures {
  /// Entry with fixture ID `index` (from 1), recorded `seconds` after the
  /// reference date (default: `index` seconds, so a higher index is newer).
  static func entry(
    _ index: UInt64,
    _ text: String,
    language: LanguageTag = .english,
    source: UtteranceSource = .text,
    seconds: TimeInterval? = nil
  ) -> HistoryEntry {
    HistoryEntry(
      id: LocalDataFixtures.historyID(index),
      text: text,
      language: language,
      source: source,
      createdAt: LocalDataFixtures.referenceDate.addingTimeInterval(seconds ?? Double(index))
    )
  }

  /// ID that no fake store holds.
  static let missingID = LocalDataFixtures.historyID(999)
}

/// History repository whose listing is scripted: the load for `heldQuery`
/// waits until the test releases it, so an older load can be made to finish
/// after a newer one. Other queries answer from `entriesByQuery`, throw
/// `errorsByQuery`, or fall through to the standard fake. All other contract
/// calls go to the standard fake (V2-T09 race and error tests).
actor ScriptedHistoryRepository: HistoryRepository {
  nonisolated var origin: ServiceOrigin { .fake }

  nonisolated let historyRetentionLimit = HistoryEntry.defaultRetentionLimit

  private let storage: FakeHistoryRepository
  private let entriesByQuery: [String: [HistoryEntry]]
  private let errorsByQuery: [String: RepositoryError]
  private let heldQuery: String?
  private var didHoldQuery = false
  private var heldLoadStarted: CheckedContinuation<Void, Never>?
  private var releaseHeldLoad: CheckedContinuation<Void, Never>?

  init(
    entriesByQuery: [String: [HistoryEntry]] = [:],
    errorsByQuery: [String: RepositoryError] = [:],
    heldQuery: String? = nil
  ) {
    self.storage = FakeHistoryRepository()
    self.entriesByQuery = entriesByQuery
    self.errorsByQuery = errorsByQuery
    self.heldQuery = heldQuery
  }

  func historyEntries(matching filter: HistoryFilter) async throws(RepositoryError)
    -> [HistoryEntry]
  {
    let query = filter.query.text
    if let heldQuery, query == heldQuery && !didHoldQuery {
      didHoldQuery = true
      heldLoadStarted?.resume()
      heldLoadStarted = nil
      await withCheckedContinuation { releaseHeldLoad = $0 }
    }
    if let error = errorsByQuery[query] {
      throw error
    }
    if let entries = entriesByQuery[query] {
      return entries
    }
    return try await storage.historyEntries(matching: filter)
  }

  /// Suspends until the held load reached the repository.
  func waitUntilHeldLoadStarts() async {
    guard !didHoldQuery else { return }
    await withCheckedContinuation { heldLoadStarted = $0 }
  }

  /// Lets the held load return its (now stale) result.
  func releaseHeldLoadResult() {
    releaseHeldLoad?.resume()
    releaseHeldLoad = nil
  }

  @discardableResult
  func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    try await storage.appendHistoryEntry(draft)
  }

  func deleteHistoryEntry(id: UUID) async throws(RepositoryError) {
    try await storage.deleteHistoryEntry(id: id)
  }

  func clearHistory() async throws(RepositoryError) {
    try await storage.clearHistory()
  }
}

/// Settings repository whose reads succeed and whose writes always fail,
/// for the error paths of the history settings (V2-T09).
actor FailingSettingsRepository: SettingsRepository {
  nonisolated var origin: ServiceOrigin { .fake }

  private let current: AppSettings

  init(settings: AppSettings = LocalDataFixtures.defaultSettings) {
    self.current = settings
  }

  func settings() throws(RepositoryError) -> AppSettings {
    current
  }

  func setHistoryEnabled(_ isEnabled: Bool) throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setProfileBasics(_ profile: ProfileBasics) throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }
}
