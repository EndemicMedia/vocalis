#if DEBUG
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
  /// Scriptable delays and error injection follow ``ScriptedCallBehavior``:
  /// call ``injectError(_:for:)`` / ``setDelay(_:for:)`` before the operation
  /// under test; a scripted error fires before validation and mutation, so a
  /// failed call always leaves the store unchanged.
  public actor FakePhraseRepository: PhraseRepository {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    private var storage: [UUID: PhraseItem]
    private var pendingDeletions: [UUID: PhraseDeletion] = [:]
    private var now: Date
    private let timeStep: TimeInterval
    private var phraseCounter: UInt64 = 0
    private var deletionCounter: UInt64 = 0
    private let behavior = ScriptedCallBehavior()

    /// Number of calls that changed stored data. No-ops and failed calls do
    /// not count.
    public private(set) var writeCount = 0

    /// Creates the fake holding `phrases`. Later items replace earlier items
    /// with the same ID.
    public init(
      phrases: [PhraseItem] = UITestLocalDataConfiguration.current.phraseSeed,
      startDate: Date = LocalDataFixtures.referenceDate,
      timeStep: TimeInterval = 1
    ) {
      let stored = UITestLocalDataConfiguration.current.load(
        [PhraseItem].self, fileName: UITestLocalDataConfiguration.phrasesFileName, seed: phrases)
      self.storage = Dictionary(stored.map { ($0.id, $0) }) { _, last in last }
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

    /// Queues `error` for the next `operation` call. See
    /// ``ScriptedCallBehavior``.
    public func injectError(_ error: RepositoryError, for operation: FakeRepositoryOperation) async
    {
      await behavior.injectError(error, for: operation)
    }

    /// Suspends every `operation` call for `duration`. See
    /// ``ScriptedCallBehavior``.
    public func setDelay(_ duration: Duration, for operation: FakeRepositoryOperation) async {
      await behavior.setDelay(duration, for: operation)
    }

    /// Number of `operation` calls seen so far.
    public func callCount(for operation: FakeRepositoryOperation) async -> Int {
      await behavior.callCount(for: operation)
    }

    /// Drops every queued error and delay; call counts are kept.
    public func clearScriptedCalls() async {
      await behavior.clearScriptedCalls()
    }

    public func phrases(matching filter: PhraseFilter) async throws(RepositoryError)
      -> [PhraseItem]
    {
      try await behavior.prepare(.phraseList)
      return storedPhrases().filter(filter.includes)
    }

    @discardableResult
    public func addPhrase(
      _ content: PhraseContent,
      source: PhraseSource,
      isFavorite: Bool
    ) async throws(RepositoryError) -> PhraseItem {
      try await behavior.prepare(.phraseAdd)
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
      persist()
      return phrase
    }

    @discardableResult
    public func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
      -> PhraseItem
    {
      try await behavior.prepare(.phraseUpdate)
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
      persist()
      return updated
    }

    @discardableResult
    public func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
      -> PhraseItem
    {
      try await behavior.prepare(.phraseSetFavorite)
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
      persist()
      return updated
    }

    @discardableResult
    public func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion {
      try await behavior.prepare(.phraseDelete)
      let current = try stored(id)
      deletionCounter += 1
      let deletion = PhraseDeletion(
        id: LocalDataFixtures.deletionID(deletionCounter),
        phrase: current
      )
      storage[id] = nil
      pendingDeletions[deletion.id] = deletion
      writeCount += 1
      persist()
      return deletion
    }

    @discardableResult
    public func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError)
      -> PhraseItem
    {
      try await behavior.prepare(.phraseUndo)
      guard pendingDeletions[deletion.id] == deletion, storage[deletion.phrase.id] == nil else {
        throw .undoUnavailable
      }
      pendingDeletions[deletion.id] = nil
      storage[deletion.phrase.id] = deletion.phrase
      writeCount += 1
      persist()
      return deletion.phrase
    }

    /// Writes the current bank to the UI-test store, when one is configured.
    private func persist() {
      UITestLocalDataConfiguration.current.save(
        storedPhrases(), fileName: UITestLocalDataConfiguration.phrasesFileName)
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
#endif
