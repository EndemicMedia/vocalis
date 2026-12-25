#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic fake for the ``CandidateSaving`` contract (V4-T01).
  ///
  /// Delegates to injected ``HistoryRecording`` and ``PhraseRepository`` fakes,
  /// so the same settings switch, validation, ordering and errors apply. No
  /// model, network or disk access of its own.
  ///
  /// Every call is appended to ``recordedSelections`` or ``savedSelections``
  /// before writing; ``lastHistoryResult``, ``lastSavedPhrase`` and
  /// ``lastError`` hold the latest outcome.
  public actor FakeCandidateSaving: CandidateSaving {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Recorder receiving history entries.
    public nonisolated let historyRecording: any HistoryRecording

    /// Repository receiving saved phrases.
    public nonisolated let phraseRepository: any PhraseRepository

    /// Every selection passed to ``recordInHistory(_:)``, in order.
    public private(set) var recordedSelections: [CandidateSelection] = []

    /// Every selection passed to ``saveAsPhrase(_:isFavorite:)``, in order.
    public private(set) var savedSelections: [CandidateSelection] = []

    /// Favorite flag of each saved phrase, parallel to ``savedSelections``.
    public private(set) var savedFavoriteFlags: [Bool] = []

    /// The latest history result.
    public private(set) var lastHistoryResult: HistoryAppendResult?

    /// The latest saved phrase.
    public private(set) var lastSavedPhrase: PhraseItem?

    /// The error thrown by the most recent call, or `nil` when it succeeded.
    public private(set) var lastError: RepositoryError?

    /// Creates the fake.
    public init(
      historyRecording: any HistoryRecording = FakeHistoryRecording(),
      phraseRepository: any PhraseRepository = FakePhraseRepository()
    ) {
      self.historyRecording = historyRecording
      self.phraseRepository = phraseRepository
    }

    @discardableResult
    public func recordInHistory(_ selection: CandidateSelection) async throws(RepositoryError)
      -> HistoryAppendResult
    {
      recordedSelections.append(selection)
      lastError = nil
      do {
        let result = try await historyRecording.record(selection)
        lastHistoryResult = result
        return result
      } catch {
        lastError = error
        throw error
      }
    }

    @discardableResult
    public func saveAsPhrase(_ selection: CandidateSelection, isFavorite: Bool)
      async throws(RepositoryError) -> PhraseItem
    {
      savedSelections.append(selection)
      savedFavoriteFlags.append(isFavorite)
      lastError = nil
      do {
        let phrase = try await phraseRepository.savePhrase(
          from: selection, isFavorite: isFavorite)
        lastSavedPhrase = phrase
        return phrase
      } catch {
        lastError = error
        throw error
      }
    }
  }
#endif
