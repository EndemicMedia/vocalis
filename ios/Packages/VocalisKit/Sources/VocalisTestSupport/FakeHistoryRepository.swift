#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for the ``HistoryRepository`` contract.
  ///
  /// Reads ``AppSettings/isHistoryEnabled`` from `settings` on every append,
  /// as the contract requires, so a test toggles history through the same
  /// ``SettingsRepository`` it injects. Deterministic: IDs come from
  /// ``LocalDataFixtures/historyID(_:)`` counting from 1, and the clock starts
  /// at `startDate` and moves forward by `timeStep` per entry appended without
  /// an explicit ``HistoryDraft/spokenAt``. An explicit `spokenAt` becomes the
  /// entry's ``HistoryEntry/createdAt`` and leaves the clock unchanged.
  ///
  /// An append suspends while it reads the settings actor, so the fake
  /// serializes calls only as far as actor isolation does; tests drive it
  /// sequentially.
  ///
  /// Scriptable delays and error injection follow ``ScriptedCallBehavior``.
  /// A scripted error on ``FakeRepositoryOperation/historyAppend`` fires
  /// before validation, before the history-enabled check, and before any
  /// mutation, so ``disabledAppendCount`` does not move for a failed call.
  /// Scripting ``FakeRepositoryOperation/settingsRead`` on the injected
  /// settings fake also fails appends, because the append reads the switch
  /// from that fake on every call.
  public actor FakeHistoryRepository: HistoryRepository, ConversationRepository {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Most entries kept; at least 1.
    public nonisolated let historyRetentionLimit: Int

    private let settingsRepository: any SettingsRepository
    private var storage: [HistoryEntry]
    private var conversationStorage: [UUID: Conversation]
    private var now: Date
    private let timeStep: TimeInterval
    private var entryCounter: UInt64 = 0
    private let behavior = ScriptedCallBehavior()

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
      entries: [HistoryEntry] = UITestLocalDataConfiguration.current.historySeed,
      retentionLimit: Int = HistoryEntry.defaultRetentionLimit,
      startDate: Date = LocalDataFixtures.referenceDate,
      timeStep: TimeInterval = 1,
      conversations: [Conversation] = []
    ) {
      self.settingsRepository = settings
      self.historyRetentionLimit = max(1, retentionLimit)
      self.storage = UITestLocalDataConfiguration.current.load(
        [HistoryEntry].self, fileName: UITestLocalDataConfiguration.historyFileName, seed: entries)
      var records: [UUID: Conversation] = [:]
      for conversation in conversations {
        records[conversation.id] = conversation
      }
      self.conversationStorage = records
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

    public func historyEntries(matching filter: HistoryFilter) async throws(RepositoryError)
      -> [HistoryEntry]
    {
      try await behavior.prepare(.historyList)
      return storedEntries().filter(filter.includes)
    }

    @discardableResult
    public func appendHistoryEntry(_ draft: HistoryDraft) async throws(RepositoryError)
      -> HistoryAppendResult
    {
      try await behavior.prepare(.historyAppend)
      try draft.validate()
      guard try await settingsRepository.isHistoryEnabled() else {
        disabledAppendCount += 1
        return .historyDisabled
      }
      entryCounter += 1
      let recordedAt = draft.spokenAt ?? now
      if draft.spokenAt == nil {
        now = now.addingTimeInterval(timeStep)
      }
      let entry = HistoryEntry(
        id: LocalDataFixtures.historyID(entryCounter),
        text: draft.text,
        language: draft.language,
        source: draft.source,
        createdAt: recordedAt,
        inputText: draft.inputText,
        modelMetadata: draft.modelMetadata,
        isUserAuthored: draft.isUserAuthored,
        styleName: draft.styleName,
        conversationID: draft.conversationID,
        speaker: draft.speaker,
        heardText: draft.heardText
      )
      let ordered = ([entry] + storage).sorted(by: HistoryEntry.precedesInList)
      storage = Array(ordered.prefix(historyRetentionLimit))
      let kept = Set(storage.compactMap(\.conversationID))
      for dropped in ordered.dropFirst(historyRetentionLimit) {
        if let id = dropped.conversationID, !kept.contains(id) {
          conversationStorage[id] = nil
        }
      }
      persist()
      return .recorded(entry)
    }

    public func deleteHistoryEntry(id: UUID) async throws(RepositoryError) {
      try await behavior.prepare(.historyDelete)
      guard let index = storage.firstIndex(where: { $0.id == id }) else {
        throw .notFound(id: id)
      }
      storage.remove(at: index)
      persist()
    }

    public func clearHistory() async throws(RepositoryError) {
      try await behavior.prepare(.historyClear)
      storage.removeAll()
      conversationStorage.removeAll()
      persist()
    }

    public func conversations() async throws(RepositoryError) -> [Conversation] {
      try await behavior.prepare(.historyList)
      return conversationStorage.values.sorted(by: Conversation.precedesInList)
    }

    @discardableResult
    public func saveConversation(_ conversation: Conversation) async throws(RepositoryError)
      -> ConversationSaveResult
    {
      try await behavior.prepare(.historyAppend)
      try conversation.validate()
      guard try await settingsRepository.isHistoryEnabled() else {
        return .historyDisabled
      }
      conversationStorage[conversation.id] = conversation
      return .saved
    }

    public func deleteConversation(id: UUID) async throws(RepositoryError) {
      try await behavior.prepare(.historyDelete)
      let hadRecord = conversationStorage.removeValue(forKey: id) != nil
      let before = storage.count
      storage.removeAll { $0.conversationID == id }
      guard hadRecord || storage.count != before else {
        throw .notFound(id: id)
      }
      persist()
    }

    /// Writes the current entries to the UI-test store, when one is configured.
    private func persist() {
      UITestLocalDataConfiguration.current.save(
        storedEntries(), fileName: UITestLocalDataConfiguration.historyFileName)
    }
  }
#endif
