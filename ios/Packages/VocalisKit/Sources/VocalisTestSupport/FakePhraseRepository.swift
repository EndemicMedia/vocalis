import Foundation
import VocalisContracts

/// In-memory fake for the ``PhraseRepository`` contract.
///
/// Deterministic: IDs come from ``LocalDataFixtures/phraseID(_:)`` and
/// undo tokens from ``LocalDataFixtures/deletionID(_:)``, counting from 1.
/// The clock starts at `startDate` and moves forward by `timeStep` after
/// every write that stamps a time. Filtering, ordering and validation use the
/// shared contract helpers, so results match the frozen rules exactly.
///
/// Scriptable delays and error injection are A4 additions (V2-T10).
public actor FakePhraseRepository: PhraseRepository {
  /// Always ``ServiceOrigin/fake``.
  public nonisolated var origin: ServiceOrigin { .fake }

  private var storage: [UUID: PhraseItem]
  private var pendingDeletions: [UUID: PhraseDeletion] = [:]
  private var now: Date
  private let timeStep: TimeInterval
  private var phraseCounter: UInt64 = 0
  private var deletionCounter: UInt64 = 0

  /// Number of calls that changed stored data. No-ops and failed calls do
  /// not count.
  public private(set) var writeCount = 0

  /// Creates the fake holding `phrases`. Later items replace earlier items
  /// with the same ID.
  public init(
    phrases: [PhraseItem] = [],
    startDate: Date = LocalDataFixtures.referenceDate,
    timeStep: TimeInterval = 1
  ) {
    self.storage = Dictionary(phrases.map { ($0.id, $0) }) { _, last in last }
    self.now = startDate
    self.timeStep = timeStep
  }

  /// Every stored phrase in list order, for store inspection in tests.
  public func storedPhrases() -> [PhraseItem] {
    storage.values.sorted(by: PhraseItem.precedesInList)
  }

  /// Number of undo tokens that are still valid.
  public var pendingUndoCount: Int {
    pendingDeletions.count
  }

  public func phrases(matching filter: PhraseFilter) throws(RepositoryError) -> [PhraseItem] {
    storedPhrases().filter(filter.includes)
  }

  @discardableResult
  public func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) throws(RepositoryError) -> PhraseItem {
    try content.validate()
    phraseCounter += 1
    let date = tick()
    let phrase = PhraseItem(
      id: LocalDataFixtures.phraseID(phraseCounter),
      text: content.text,
      language: content.language,
      tags: content.tags,
      isFavorite: isFavorite,
      source: source,
      createdAt: date,
      updatedAt: date
    )
    storage[phrase.id] = phrase
    writeCount += 1
    return phrase
  }

  @discardableResult
  public func updatePhrase(id: UUID, with content: PhraseContent) throws(RepositoryError)
    -> PhraseItem
  {
    try content.validate()
    let current = try stored(id)
    guard current.content != content else {
      return current
    }
    let updated = PhraseItem(
      id: current.id,
      text: content.text,
      language: content.language,
      tags: content.tags,
      isFavorite: current.isFavorite,
      source: current.source,
      createdAt: current.createdAt,
      updatedAt: tick()
    )
    storage[id] = updated
    writeCount += 1
    return updated
  }

  @discardableResult
  public func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) throws(RepositoryError)
    -> PhraseItem
  {
    let current = try stored(id)
    guard current.isFavorite != isFavorite else {
      return current
    }
    let updated = PhraseItem(
      id: current.id,
      text: current.text,
      language: current.language,
      tags: current.tags,
      isFavorite: isFavorite,
      source: current.source,
      createdAt: current.createdAt,
      updatedAt: tick()
    )
    storage[id] = updated
    writeCount += 1
    return updated
  }

  @discardableResult
  public func deletePhrase(id: UUID) throws(RepositoryError) -> PhraseDeletion {
    let current = try stored(id)
    deletionCounter += 1
    let deletion = PhraseDeletion(
      id: LocalDataFixtures.deletionID(deletionCounter),
      phrase: current
    )
    storage[id] = nil
    pendingDeletions[deletion.id] = deletion
    writeCount += 1
    return deletion
  }

  @discardableResult
  public func undoPhraseDeletion(_ deletion: PhraseDeletion) throws(RepositoryError)
    -> PhraseItem
  {
    guard pendingDeletions[deletion.id] == deletion, storage[deletion.phrase.id] == nil else {
      throw .undoUnavailable
    }
    pendingDeletions[deletion.id] = nil
    storage[deletion.phrase.id] = deletion.phrase
    writeCount += 1
    return deletion.phrase
  }

  private func stored(_ id: UUID) throws(RepositoryError) -> PhraseItem {
    guard let phrase = storage[id] else {
      throw .notFound(id: id)
    }
    return phrase
  }

  private func tick() -> Date {
    let date = now
    now = now.addingTimeInterval(timeStep)
    return date
  }
}
