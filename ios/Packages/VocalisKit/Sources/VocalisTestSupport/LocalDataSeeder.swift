#if DEBUG
  import Foundation
  import VocalisContracts

  /// The three fakes wired as one store: the history fake reads the same
  /// settings fake the test toggles, as a real store would (V2-T10).
  public struct LocalDataFakes: Sendable {
    /// In-memory phrase bank fake.
    public let phrases: FakePhraseRepository

    /// In-memory history fake, reading ``settings`` on every append.
    public let history: FakeHistoryRepository

    /// In-memory settings fake backing ``history``.
    public let settings: FakeSettingsRepository

    /// Creates the bundle.
    public init(
      phrases: FakePhraseRepository,
      history: FakeHistoryRepository,
      settings: FakeSettingsRepository
    ) {
      self.phrases = phrases
      self.history = history
      self.settings = settings
    }

    /// Fresh-install fakes: empty phrase bank and history, defaults
    /// settings, unless seeded arguments say otherwise.
    public static func make(
      phrases: [PhraseItem] = [],
      historyEntries: [HistoryEntry] = [],
      settings: AppSettings = LocalDataFixtures.defaultSettings,
      retentionLimit: Int = HistoryEntry.defaultRetentionLimit,
      startDate: Date = LocalDataFixtures.referenceDate,
      timeStep: TimeInterval = 1
    ) -> LocalDataFakes {
      let settingsFake = FakeSettingsRepository(settings: settings)
      return LocalDataFakes(
        phrases: FakePhraseRepository(
          phrases: phrases, startDate: startDate, timeStep: timeStep),
        history: FakeHistoryRepository(
          settings: settingsFake,
          entries: historyEntries,
          retentionLimit: retentionLimit,
          startDate: startDate,
          timeStep: timeStep
        ),
        settings: settingsFake
      )
    }

    /// Fakes holding exactly `snapshot`'s contents, as a relaunch after a
    /// snapshot round-trip must. Undo tokens from before the snapshot are
    /// not carried over: a fresh phrase fake rejects them.
    public static func make(
      from snapshot: LocalDataSnapshot,
      startDate: Date = LocalDataFixtures.referenceDate,
      timeStep: TimeInterval = 1
    ) -> LocalDataFakes {
      make(
        phrases: snapshot.phrases,
        historyEntries: snapshot.history,
        settings: snapshot.settings,
        startDate: startDate,
        timeStep: timeStep
      )
    }
  }

  /// Deterministic seeding helpers over the repository protocols (V2-T10).
  ///
  /// Idempotency here is keyed on exact `(text, language)` for phrases and
  /// `(text, language, source)` for history: re-running a seed installs
  /// nothing twice and never overwrites an existing item with the same key.
  /// Whether a *deleted* seed stays deleted across relaunches is the
  /// production seed runner's persistent marker (V2-T05); the fake has no
  /// such marker, and that gap is recorded in the V2-T10 handoff for A3.
  public enum LocalDataSeeder {
    /// Installs every spec whose `(text, language)` is not already present,
    /// as a seeded phrase. Returns only the newly added phrases, in spec
    /// order.
    @discardableResult
    public static func seedPhrases(
      _ specs: [SeedPhraseSpec],
      into repository: any PhraseRepository
    ) async throws(RepositoryError) -> [PhraseItem] {
      let existing = try await repository.allPhrases()
      let present = Set(existing.map { SeedKey(text: $0.text, language: $0.language) })
      var added: [PhraseItem] = []
      for spec in specs {
        let key = SeedKey(text: spec.text, language: spec.language)
        guard !present.contains(key) else {
          continue
        }
        let phrase = try await repository.addPhrase(
          spec.content, source: .seeded, isFavorite: spec.isFavorite)
        added.append(phrase)
      }
      return added
    }

    /// Installs the default ``LocalDataFixtures/seedPhraseSpecs``.
    @discardableResult
    public static func seedStarterPhrases(
      into repository: any PhraseRepository
    ) async throws(RepositoryError) -> [PhraseItem] {
      try await seedPhrases(LocalDataFixtures.seedPhraseSpecs, into: repository)
    }

    /// Appends every draft whose `(text, language, source)` is not already
    /// recorded. Returns the recorded entries (`nil` results, i.e.
    /// history-disabled appends, are not returned and install nothing).
    @discardableResult
    public static func seedHistory(
      _ drafts: [HistoryDraft],
      into repository: any HistoryRepository
    ) async throws(RepositoryError) -> [HistoryEntry] {
      let existing = try await repository.allHistoryEntries()
      let present = Set(
        existing.map { HistoryKey(text: $0.text, language: $0.language, source: $0.source) })
      var recorded: [HistoryEntry] = []
      for draft in drafts {
        let key = HistoryKey(text: draft.text, language: draft.language, source: draft.source)
        guard !present.contains(key) else {
          continue
        }
        if let entry = try await repository.appendHistoryEntry(draft).entry {
          recorded.append(entry)
        }
      }
      return recorded
    }

    private struct SeedKey: Hashable {
      let text: String
      let language: LanguageTag
    }

    private struct HistoryKey: Hashable {
      let text: String
      let language: LanguageTag
      let source: UtteranceSource
    }
  }
#endif
