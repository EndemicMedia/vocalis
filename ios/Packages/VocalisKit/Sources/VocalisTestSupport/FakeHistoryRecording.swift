#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic fake for the ``HistoryRecording`` contract (V3-T01).
  ///
  /// Delegates each validated utterance's ``SpokenUtterance/historyDraft()`` to
  /// the injected ``HistoryRepository``, so the same settings switch, retention
  /// limit, ordering and errors apply. No model, network or disk access of its
  /// own.
  ///
  /// Every ``record(_:)`` attempt is appended to ``calls`` before validation so
  /// tests can inspect attempted inputs. Only successful
  /// ``HistoryAppendResult/recorded(_:)`` results enter ``recordedUtterances``.
  /// ``lastResult`` holds the latest returned result (including
  /// ``HistoryAppendResult/historyDisabled``); ``lastError`` holds the error
  /// thrown by the most recent call, or `nil` when that call returned a result.
  public actor FakeHistoryRecording: HistoryRecording {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Repository receiving validated drafts.
    public nonisolated let repository: any HistoryRepository

    /// Every recorded call's utterance, in order, including rejected attempts.
    public private(set) var calls: [SpokenUtterance] = []

    /// Utterances whose repository result was
    /// ``HistoryAppendResult/recorded(_:)``, in order.
    public private(set) var recordedUtterances: [SpokenUtterance] = []

    /// The latest result returned by ``record(_:)``.
    public private(set) var lastResult: HistoryAppendResult?

    /// The error thrown by the most recent call, or `nil` when it returned.
    public private(set) var lastError: RepositoryError?

    /// Creates the fake delegating to `repository`.
    ///
    /// - Parameter repository: Store for history drafts; a fresh
    ///   ``FakeHistoryRepository`` by default.
    public init(repository: any HistoryRepository = FakeHistoryRepository()) {
      self.repository = repository
    }

    /// Drops call logs and outcomes. The underlying repository is untouched.
    public func reset() {
      calls.removeAll()
      recordedUtterances.removeAll()
      lastResult = nil
      lastError = nil
    }

    @discardableResult
    public func record(_ utterance: SpokenUtterance) async throws(RepositoryError)
      -> HistoryAppendResult
    {
      calls.append(utterance)
      lastError = nil
      do {
        try utterance.validate()
        let result = try await repository.appendHistoryEntry(utterance.historyDraft())
        lastResult = result
        if case .recorded = result {
          recordedUtterances.append(utterance)
        }
        return result
      } catch {
        lastError = error
        throw error
      }
    }
  }
#endif
