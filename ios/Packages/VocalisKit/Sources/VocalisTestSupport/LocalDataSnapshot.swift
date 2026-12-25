#if DEBUG
  import Foundation
  import VocalisContracts

  /// Codable snapshot of one whole local store: phrases, history, settings
  /// and the schema version they were written with (V2-T10).
  ///
  /// This is a test-support and fixture format. It lets suites prove
  /// round-trip and relaunch behavior against the contracts now, and gives
  /// the persistence target (V2-T03) a versioned on-disk shape to migrate
  /// from; it is not the production SwiftData/SQLite schema.
  public struct LocalDataSnapshot: Hashable, Sendable, Codable {
    /// Schema version of the snapshot. The current fixture version is
    /// ``FixtureSchemaMigrator/currentVersion`` (v2): v1 snapshots stored
    /// `primaryLanguage` flat on settings, v2 nests it under `profile`.
    public var schemaVersion: DataSchemaVersion

    /// Phrase bank contents, any order; repositories order on read.
    public var phrases: [PhraseItem]

    /// History entries, any order; repositories order on read.
    public var history: [HistoryEntry]

    /// Settings snapshot, including the history switch.
    public var settings: AppSettings

    /// Creates a snapshot.
    public init(
      schemaVersion: DataSchemaVersion,
      phrases: [PhraseItem],
      history: [HistoryEntry],
      settings: AppSettings
    ) {
      self.schemaVersion = schemaVersion
      self.phrases = phrases
      self.history = history
      self.settings = settings
    }

    /// Deterministic encoding: sorted keys, so equal snapshots encode to
    /// equal bytes and tests can compare stores byte for byte.
    public func encodedData() throws -> Data {
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.sortedKeys]
      return try encoder.encode(self)
    }

    /// Decodes a snapshot produced by ``encodedData()`` or by a fixture file.
    public init(data: Data) throws {
      self = try JSONDecoder().decode(LocalDataSnapshot.self, from: data)
    }

    /// Captures the current contents of three repositories that belong to
    /// one store (the settings fake must be the one the history fake reads).
    public static func capture(
      phrases phrasesRepository: any PhraseRepository,
      history historyRepository: any HistoryRepository,
      settings settingsRepository: any SettingsRepository,
      schemaVersion: DataSchemaVersion = FixtureSchemaMigrator.currentVersion
    ) async throws(RepositoryError) -> LocalDataSnapshot {
      LocalDataSnapshot(
        schemaVersion: schemaVersion,
        phrases: try await phrasesRepository.allPhrases(),
        history: try await historyRepository.allHistoryEntries(),
        settings: try await settingsRepository.settings()
      )
    }
  }

  /// Fixture-side stepwise migration (V2-T10): v1 snapshot -> v2 snapshot.
  ///
  /// Test support only. It pins the migration semantics the production
  /// pipeline (V2-T03) must keep, against hand-written fixture files:
  ///
  /// - Forward only, one version at a time; the target is always
  ///   ``currentVersion`` (v2).
  /// - Idempotent: migrating a current snapshot returns it unchanged.
  /// - Atomic cutover: migration is a pure function of the input bytes. A
  ///   failure throws ``RepositoryError/migrationFailed(from:to:)`` (or
  ///   ``storeCorrupted`` / ``schemaTooNew`` as appropriate) and the input
  ///   bytes are untouched, so the caller can retry from the same bytes.
  /// - Nothing is silently dropped: undecodable or unversioned input is
  ///   rejected, never replaced with an empty store.
  public enum FixtureSchemaMigrator {
    /// Oldest fixture version: settings carried a flat `primaryLanguage`.
    public static let legacyVersion = DataSchemaVersion.initial

    /// Version snapshots are migrated to (v2, ``legacyVersion``'s `next`).
    public static var currentVersion: DataSchemaVersion {
      legacyVersion.next
    }

    private struct VersionProbe: Decodable {
      let schemaVersion: Int
    }

    private struct LegacySettings: Decodable {
      let isHistoryEnabled: Bool
      let primaryLanguage: LanguageTag
    }

    private struct LegacySnapshot: Decodable {
      let schemaVersion: Int
      let phrases: [PhraseItem]
      let history: [HistoryEntry]
      let settings: LegacySettings
    }

    /// Migrates `data` to ``currentVersion``.
    ///
    /// - Parameter simulatingFailureFrom: when set to the version a step
    ///   starts from, that step fails with
    ///   ``RepositoryError/migrationFailed(from:to:)`` before producing any
    ///   output, simulating a crash or write failure mid-migration. The
    ///   input bytes are the caller's; they are never modified.
    /// - Throws: ``RepositoryError/schemaTooNew(stored:supported:)`` for a
    ///   snapshot newer than ``currentVersion``;
    ///   ``RepositoryError/storeCorrupted`` for unreadable, unversioned or
    ///   malformed input; ``RepositoryError/migrationFailed(from:to:)`` for
    ///   a failed step.
    public static func migrateToCurrent(
      _ data: Data,
      simulatingFailureFrom failingVersion: DataSchemaVersion? = nil
    ) throws(RepositoryError) -> LocalDataSnapshot {
      let probe: VersionProbe
      do {
        probe = try JSONDecoder().decode(VersionProbe.self, from: data)
      } catch {
        throw .storeCorrupted
      }
      guard let storedVersion = DataSchemaVersion(rawValue: probe.schemaVersion) else {
        throw .storeCorrupted
      }
      guard storedVersion <= currentVersion else {
        throw .schemaTooNew(stored: storedVersion, supported: currentVersion)
      }
      if storedVersion == currentVersion {
        return try decodeCurrent(data)
      }
      // One step at a time: today that is exactly v1 -> v2. A future step
      // registers here as v2 -> v3 before `currentVersion` grows.
      guard storedVersion == legacyVersion else {
        throw .migrationFailed(from: storedVersion, to: currentVersion)
      }
      if failingVersion == storedVersion {
        throw .migrationFailed(from: storedVersion, to: storedVersion.next)
      }
      let legacy: LegacySnapshot
      do {
        legacy = try JSONDecoder().decode(LegacySnapshot.self, from: data)
      } catch {
        throw .storeCorrupted
      }
      guard legacy.schemaVersion == storedVersion.rawValue else {
        throw .storeCorrupted
      }
      return LocalDataSnapshot(
        schemaVersion: currentVersion,
        phrases: legacy.phrases,
        history: legacy.history,
        settings: AppSettings(
          isHistoryEnabled: legacy.settings.isHistoryEnabled,
          profile: ProfileBasics(
            displayName: nil,
            primaryLanguage: legacy.settings.primaryLanguage
          )
        )
      )
    }

    private static func decodeCurrent(_ data: Data) throws(RepositoryError) -> LocalDataSnapshot {
      do {
        let snapshot = try JSONDecoder().decode(LocalDataSnapshot.self, from: data)
        guard snapshot.schemaVersion == currentVersion else {
          throw RepositoryError.storeCorrupted
        }
        return snapshot
      } catch let error as RepositoryError {
        throw error
      } catch {
        throw .storeCorrupted
      }
    }
  }
#endif
