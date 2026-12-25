#if DEBUG
  import Foundation
  import VocalisContracts

  /// One repository operation a test can script on the in-memory fakes.
  ///
  /// Operation names are per protocol (`phrase*`, `history*`, `settings*`) so
  /// one fake only accepts the cases of its own protocol; scripting another
  /// protocol's case is a no-op that simply never fires.
  public enum FakeRepositoryOperation: String, Sendable, Hashable, CaseIterable {
    /// `PhraseRepository/phrases(matching:)`
    case phraseList

    /// `PhraseRepository/addPhrase(_:source:isFavorite:)`
    case phraseAdd

    /// `PhraseRepository/updatePhrase(id:with:)`
    case phraseUpdate

    /// `PhraseRepository/setFavorite(_:forPhraseID:)`
    case phraseSetFavorite

    /// `PhraseRepository/deletePhrase(id:)`
    case phraseDelete

    /// `PhraseRepository/undoPhraseDeletion(_:)`
    case phraseUndo

    /// `HistoryRepository/historyEntries(matching:)`
    case historyList

    /// `HistoryRepository/appendHistoryEntry(_:)`
    case historyAppend

    /// `HistoryRepository/deleteHistoryEntry(id:)`
    case historyDelete

    /// `HistoryRepository/clearHistory()`
    case historyClear

    /// `SettingsRepository/settings()`
    case settingsRead

    /// `SettingsRepository/setHistoryEnabled(_:)`
    case settingsSetHistoryEnabled

    /// `SettingsRepository/setProfileBasics(_:)`
    case settingsSetProfile
    case settingsSetConversation
    case settingsSetPersonalization
    case settingsSetFirstRun
  }

  /// Scriptable delay and error injection shared by the repository fakes
  /// (V2-T10).
  ///
  /// Semantics, identical on every fake so suites can rely on them without
  /// per-fake surprises:
  ///
  /// - Scripted behavior fires at the very start of an operation, before
  ///   validation and before any mutation. A scripted error therefore proves
  ///   atomicity (nothing changed) even for otherwise-invalid input, and the
  ///   error a test scripts is the error it observes.
  /// - Injected errors are one-shot FIFO queues per operation: each call
  ///   consumes at most one queued error, then behaves normally again.
  /// - Delays are applied on every call for the operation until cleared.
  ///   Tests assert outcomes, never wall-clock durations, so a scripted
  ///   delay cannot make a suite flaky; use a tiny duration (or zero) unless
  ///   the point is only that the call still suspends and resumes correctly.
  /// - `callCount` counts calls that reached the operation (scripted or
  ///   not); it does not count calls a caller never made.
  ///
  /// The control is its own actor so a fake can `await` it without mutating
  /// actor-isolated state across a suspension. `prepare` records the call
  /// and pops the queued error before suspending, so re-entrant calls
  /// during a scripted delay observe consistent queues.
  public actor ScriptedCallBehavior {
    private var errorQueues: [FakeRepositoryOperation: [RepositoryError]] = [:]
    private var delays: [FakeRepositoryOperation: Duration] = [:]
    private var counts: [FakeRepositoryOperation: Int] = [:]

    /// Creates empty behavior: no delays, no injected errors.
    public init() {}

    /// Queues `error` to be thrown by the next not-yet-scripted call of
    /// `operation`. Multiple calls queue in order.
    public func injectError(_ error: RepositoryError, for operation: FakeRepositoryOperation) {
      errorQueues[operation, default: []].append(error)
    }

    /// Sets the suspension applied at the start of every `operation` call.
    public func setDelay(_ duration: Duration, for operation: FakeRepositoryOperation) {
      delays[operation] = duration
    }

    /// Sets the suspension of `operation` from a nanosecond count.
    public func setDelay(nanoseconds: UInt64, for operation: FakeRepositoryOperation) {
      delays[operation] = Duration.nanoseconds(Int64(min(nanoseconds, UInt64(Int64.max))))
    }

    /// Number of `operation` calls this behavior has seen.
    public func callCount(for operation: FakeRepositoryOperation) -> Int {
      counts[operation, default: 0]
    }

    /// Whether an injected error is still queued for `operation`.
    public func hasScriptedError(for operation: FakeRepositoryOperation) -> Bool {
      !(errorQueues[operation] ?? []).isEmpty
    }

    /// Drops every queued error and delay. Call counts are kept so a test can
    /// still assert how many calls happened before clearing.
    public func clearScriptedCalls() {
      errorQueues.removeAll()
      delays.removeAll()
    }

    /// Records one call of `operation`, suspends for its scripted delay,
    /// then throws its next queued scripted error, if any.
    ///
    /// - Throws: the next queued scripted error for `operation`, unchanged.
    public func prepare(_ operation: FakeRepositoryOperation) async throws(RepositoryError) {
      counts[operation, default: 0] += 1
      let delay = delays[operation]
      var queued = errorQueues[operation] ?? []
      let error = queued.isEmpty ? nil : queued.removeFirst()
      errorQueues[operation] = queued
      if let delay {
        try? await Task.sleep(for: delay)
      }
      if let error {
        throw error
      }
    }
  }
#endif
