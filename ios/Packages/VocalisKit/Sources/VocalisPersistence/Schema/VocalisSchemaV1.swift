import Foundation
import SwiftData
import VocalisContracts

/// Version 1 of the Vocalis store schema (V2-T03, NFR-046).
///
/// This is the first and, for V2, only version: phrase bank, history,
/// settings/profile basics, and the `DataSchemaVersion` stamp. It is the v1
/// initial schema that ``VocalisMigrationPlan`` migrates empty (fresh
/// install) stores to. Never edit this type once shipped; a schema change
/// adds a new versioned schema and a forward-only migration stage instead.
///
/// Models are nested per version so a future v2 keeps its own model types
/// and v1 stores stay readable by the migration plan. These types are an
/// implementation detail of `VocalisPersistence`: callers outside this
/// target see only the value types in `VocalisContracts`, and create or read
/// records through the mapping initializers and accessors below.
public enum VocalisSchemaV1: VersionedSchema {
  /// Version 1, written as `DataSchemaVersion.initial` in the store stamp.
  public static let versionIdentifier = Schema.Version(1, 0, 0)

  /// Every model in v1.
  public static var models: [any PersistentModel.Type] {
    [PhraseRecord.self, HistoryRecord.self, SettingsRecord.self, SchemaVersionRecord.self]
  }

  /// One phrase bank row.
  @Model
  public final class PhraseRecord {
    /// Stable identity, from ``PhraseItem/id``.
    @Attribute(.unique) public var id: UUID

    /// Phrase text, exactly as authored (FR-099).
    public var text: String

    /// ``LanguageTag/rawValue`` of the phrase language.
    public var languageRaw: String

    /// Tags in display order.
    public var tags: [String]

    /// Whether the phrase is a favorite (FR-048).
    public var isFavorite: Bool

    /// ``PhraseSource/rawValue`` of where the phrase came from.
    public var sourceRaw: String

    /// When the phrase was added. Never changes, also not on undo.
    public var createdAt: Date

    /// When the phrase content or favorite flag last changed.
    public var updatedAt: Date

    /// Creates a row from a contract snapshot.
    public init(item: PhraseItem) {
      self.id = item.id
      self.text = item.text
      self.languageRaw = item.language.rawValue
      self.tags = item.tags
      self.isFavorite = item.isFavorite
      self.sourceRaw = item.source.rawValue
      self.createdAt = item.createdAt
      self.updatedAt = item.updatedAt
    }

    /// The contract snapshot for this row, or `nil` when a stored raw value
    /// is not a valid language tag or phrase source. A `nil` result means the
    /// row is damaged; it is never silently rewritten to a default.
    public var phraseItem: PhraseItem? {
      guard let language = LanguageTag(rawValue: languageRaw),
        let source = PhraseSource(rawValue: sourceRaw)
      else {
        return nil
      }
      return PhraseItem(
        id: id,
        text: text,
        language: language,
        tags: tags,
        isFavorite: isFavorite,
        source: source,
        createdAt: createdAt,
        updatedAt: updatedAt
      )
    }
  }

  /// One recorded utterance row (FR-063).
  @Model
  public final class HistoryRecord {
    /// Stable identity, from ``HistoryEntry/id``.
    @Attribute(.unique) public var id: UUID

    /// Utterance text, exactly as output (FR-099).
    public var text: String

    /// ``LanguageTag/rawValue`` of the utterance language.
    public var languageRaw: String

    /// ``UtteranceSource/rawValue`` of how the utterance was produced.
    public var sourceRaw: String

    /// When the utterance was recorded. Orders the history list.
    public var createdAt: Date

    /// Creates a row from a contract snapshot.
    public init(entry: HistoryEntry) {
      self.id = entry.id
      self.text = entry.text
      self.languageRaw = entry.language.rawValue
      self.sourceRaw = entry.source.rawValue
      self.createdAt = entry.createdAt
    }

    /// The contract snapshot for this row, or `nil` when a stored raw value
    /// is not a valid language tag or utterance source.
    public var historyEntry: HistoryEntry? {
      guard let language = LanguageTag(rawValue: languageRaw),
        let source = UtteranceSource(rawValue: sourceRaw)
      else {
        return nil
      }
      return HistoryEntry(
        id: id,
        text: text,
        language: language,
        source: source,
        createdAt: createdAt
      )
    }
  }

  /// The singleton settings/profile row (``AppSettings`` + `ProfileBasics`).
  ///
  /// The factory and the settings repository (V2-T04) keep at most one row,
  /// with ``singletonID``. No row means fresh-install defaults; see
  /// ``AppSettings/defaults(primaryLanguage:)``.
  @Model
  public final class SettingsRecord {
    /// Identity of the single settings row.
    public static let singletonID = UUID(
      uuid: (
        0x56, 0x4F, 0x43, 0x41, 0x4C, 0x49, 0x53, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01
      )
    )

    /// Row identity, always ``singletonID``.
    @Attribute(.unique) public var id: UUID

    /// Whether utterances are recorded in history (FR-066).
    public var isHistoryEnabled: Bool

    /// Profile display name, exactly as given, or `nil` when unset.
    public var displayName: String?

    /// ``LanguageTag/rawValue`` of the profile primary language.
    public var primaryLanguageRaw: String

    /// Creates the settings row from a contract snapshot.
    public init(settings: AppSettings) {
      self.id = Self.singletonID
      self.isHistoryEnabled = settings.isHistoryEnabled
      self.displayName = settings.profile.displayName
      self.primaryLanguageRaw = settings.profile.primaryLanguage.rawValue
    }

    /// The contract snapshot for this row, or `nil` when the stored primary
    /// language is not a valid language tag.
    public var appSettings: AppSettings? {
      guard let primaryLanguage = LanguageTag(rawValue: primaryLanguageRaw) else {
        return nil
      }
      return AppSettings(
        isHistoryEnabled: isHistoryEnabled,
        profile: ProfileBasics(
          displayName: displayName,
          primaryLanguage: primaryLanguage
        )
      )
    }
  }

  /// The stored schema version metadata (NFR-046).
  ///
  /// Exactly one row per store, written by `PersistenceStoreFactory` when a
  /// store is opened or migrated. Its `versionRaw` is a
  /// ``DataSchemaVersion/rawValue``; the factory refuses to open a store
  /// whose stamp is unreadable (below 1), duplicated, or newer than the
  /// version this build writes, and leaves such a store untouched.
  @Model
  public final class SchemaVersionRecord {
    /// Row identity, unique per store.
    @Attribute(.unique) public var id: UUID

    /// ``DataSchemaVersion/rawValue`` this store was written at.
    public var versionRaw: Int

    /// When the stamp was written. Diagnostic only; carries no user content.
    public var updatedAt: Date

    /// Creates the stamp row for `version`.
    public init(version: DataSchemaVersion, updatedAt: Date = Date()) {
      self.id = UUID()
      self.versionRaw = version.rawValue
      self.updatedAt = updatedAt
    }

    /// The stamped version, or `nil` when `versionRaw` is below 1, which the
    /// factory reports as ``RepositoryError/storeCorrupted``.
    public var schemaVersion: DataSchemaVersion? {
      DataSchemaVersion(rawValue: versionRaw)
    }
  }
}
