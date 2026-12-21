import Foundation
import SwiftData
import VocalisContracts

/// Version 2 of the Vocalis store schema (V4-T09, NFR-046).
///
/// Extends v1 with the V4 expansion data:
/// - History rows keep the V4-T01 `HistoryEntry` fields: input fragment,
///   model provenance, user-authored flag and style name.
/// - `ExpansionActivityRecord` is the content-free audit of model actions
///   (selected model, time, outcome, failure code, candidate rank, guardrail
///   verdict summary).
/// - `CandidateFeedbackRecord` is the local feedback hook storage V5 can use.
///
/// Every new history column is optional or has a default, so v1 rows written
/// by V2/V3 code migrate with `nil`/`false` and read back as
/// ``UtteranceModelMetadata/notApplicable``, `isUserAuthored == false` and no
/// style. Never edit this type once shipped; a further change adds v3.
public enum VocalisSchemaV2: VersionedSchema {
  /// Version 2, written as `DataSchemaVersion(rawValue: 2)` in the stamp.
  public static let versionIdentifier = Schema.Version(2, 0, 0)

  /// Every model in v2.
  public static var models: [any PersistentModel.Type] {
    [
      PhraseRecord.self,
      HistoryRecord.self,
      SettingsRecord.self,
      SchemaVersionRecord.self,
      ExpansionActivityRecord.self,
      CandidateFeedbackRecord.self,
    ]
  }

  /// One phrase bank row. Same shape as v1.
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

  /// One recorded utterance row (FR-063), with the V4 expansion fields.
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

    /// Fragment the candidate expanded, or `nil` (V4-T01).
    public var inputText: String?

    /// Flat model provenance columns. All `nil` means
    /// ``UtteranceModelMetadata/notApplicable``, which is what v1 rows read as.
    public var modelID: String?
    public var modelDisplayName: String?
    public var modelVersion: String?
    public var modelQuantization: String?
    public var modelRuntimeIdentifier: String?
    public var modelContextWindowTokens: Int?

    /// Whether the text is the user's own wording, typed or edited (V4-T01).
    /// Defaults to `false` for v1 rows.
    public var isUserAuthored: Bool = false

    /// Style preset name active at generation time, or `nil` (V4-T01).
    public var styleName: String?

    /// Creates a row from a contract snapshot.
    public init(entry: HistoryEntry) {
      self.id = entry.id
      self.text = entry.text
      self.languageRaw = entry.language.rawValue
      self.sourceRaw = entry.source.rawValue
      self.createdAt = entry.createdAt
      self.inputText = entry.inputText
      self.isUserAuthored = entry.isUserAuthored
      self.styleName = entry.styleName
      switch entry.modelMetadata {
      case .notApplicable:
        self.modelID = nil
        self.modelDisplayName = nil
        self.modelVersion = nil
        self.modelQuantization = nil
        self.modelRuntimeIdentifier = nil
        self.modelContextWindowTokens = nil
      case .localLLM(let metadata):
        self.modelID = metadata.id
        self.modelDisplayName = metadata.displayName
        self.modelVersion = metadata.version
        self.modelQuantization = metadata.quantization
        self.modelRuntimeIdentifier = metadata.runtimeIdentifier
        self.modelContextWindowTokens = metadata.contextWindowTokens
      }
    }

    /// Model provenance this row stores; ``UtteranceModelMetadata/notApplicable``
    /// when the row predates the V4 columns or no model produced the text.
    public var modelMetadata: UtteranceModelMetadata {
      VocalisSchemaV2.modelMetadata(
        id: modelID,
        displayName: modelDisplayName,
        version: modelVersion,
        quantization: modelQuantization,
        runtimeIdentifier: modelRuntimeIdentifier,
        contextWindowTokens: modelContextWindowTokens
      )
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
        createdAt: createdAt,
        inputText: inputText,
        modelMetadata: modelMetadata,
        isUserAuthored: isUserAuthored,
        styleName: styleName
      )
    }
  }

  /// The singleton settings/profile row. Same shape as v1.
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

  /// The stored schema version metadata (NFR-046). Same shape as v1.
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

  /// One content-free audit row for a model action (V4-T09).
  ///
  /// It records which model ran, when, the outcome, a failure code, the
  /// selected candidate's rank and edited flag, and the guardrail verdict
  /// summary. It never stores candidate or fragment text (NFR-023).
  @Model
  public final class ExpansionActivityRecord {
    /// Stable identity, from ``ExpansionActivity/id``.
    @Attribute(.unique) public var id: UUID

    /// When the action happened.
    public var occurredAt: Date

    /// History entry the action produced, when it recorded one.
    public var historyEntryID: UUID?

    /// ``ExpansionActivity/Outcome/rawValue``.
    public var outcomeRaw: String

    /// Content-free failure code, or `nil` on success.
    public var failureCode: String?

    /// Flat model provenance columns; all `nil` when no model was involved.
    public var modelID: String?
    public var modelDisplayName: String?
    public var modelVersion: String?
    public var modelQuantization: String?
    public var modelRuntimeIdentifier: String?
    public var modelContextWindowTokens: Int?

    /// 1-based rank of the selected candidate, or `nil`.
    public var candidateRank: Int?

    /// Whether the selected candidate was edited.
    public var wasEdited: Bool = false

    /// Highest guardrail severity, as ``GuardrailSeverity/rawValue``.
    public var guardrailSeverityRaw: String?

    /// Guardrail rule raw values, comma-separated, in verdict order.
    public var guardrailRulesRaw: String?

    /// Creates a row from a value.
    public init(activity: ExpansionActivity) {
      self.id = activity.id
      self.occurredAt = activity.occurredAt
      self.historyEntryID = activity.historyEntryID
      self.outcomeRaw = activity.outcome.rawValue
      self.failureCode = activity.failureCode
      self.candidateRank = activity.candidateRank
      self.wasEdited = activity.isEdited
      if let metadata = activity.modelMetadata {
        self.modelID = metadata.id
        self.modelDisplayName = metadata.displayName
        self.modelVersion = metadata.version
        self.modelQuantization = metadata.quantization
        self.modelRuntimeIdentifier = metadata.runtimeIdentifier
        self.modelContextWindowTokens = metadata.contextWindowTokens
      } else {
        self.modelID = nil
        self.modelDisplayName = nil
        self.modelVersion = nil
        self.modelQuantization = nil
        self.modelRuntimeIdentifier = nil
        self.modelContextWindowTokens = nil
      }
      if let summary = activity.guardrailSummary {
        self.guardrailSeverityRaw = summary.severity?.rawValue
        self.guardrailRulesRaw = summary.rules.map(\.rawValue).joined(separator: ",")
      } else {
        self.guardrailSeverityRaw = nil
        self.guardrailRulesRaw = nil
      }
    }

    /// Model provenance, or `nil` when no model was involved.
    public var modelMetadata: LLMModelMetadata? {
      guard let modelID, let modelDisplayName, let modelVersion else {
        return nil
      }
      return LLMModelMetadata(
        id: modelID,
        displayName: modelDisplayName,
        version: modelVersion,
        quantization: modelQuantization,
        runtimeIdentifier: modelRuntimeIdentifier,
        contextWindowTokens: modelContextWindowTokens
      )
    }

    /// The value for this row, or `nil` when `outcomeRaw` is not a known
    /// outcome. A `nil` result means the row is damaged; it is never silently
    /// rewritten to a default.
    public var activity: ExpansionActivity? {
      guard let outcome = ExpansionActivity.Outcome(rawValue: outcomeRaw) else {
        return nil
      }
      let severity = guardrailSeverityRaw.flatMap(GuardrailSeverity.init(rawValue:))
      let rules =
        guardrailRulesRaw?
        .split(separator: ",")
        .compactMap { GuardrailRule(rawValue: String($0)) } ?? []
      let summary: GuardrailSummary? =
        severity == nil && rules.isEmpty
        ? nil : GuardrailSummary(severity: severity, rules: rules)
      return ExpansionActivity(
        id: id,
        occurredAt: occurredAt,
        historyEntryID: historyEntryID,
        modelMetadata: modelMetadata,
        outcome: outcome,
        failureCode: failureCode,
        candidateRank: candidateRank,
        isEdited: wasEdited,
        guardrailSummary: summary
      )
    }
  }

  /// One local feedback hook row (V4-T09). The feedback UI is V5.
  ///
  /// References history or phrase rows by ID and stores a rating plus an
  /// optional content-free reason code; never user text.
  @Model
  public final class CandidateFeedbackRecord {
    /// Stable identity, from ``CandidateFeedback/id``.
    @Attribute(.unique) public var id: UUID

    /// When the feedback was recorded.
    public var createdAt: Date

    /// History entry the feedback is about, or `nil`.
    public var historyEntryID: UUID?

    /// Phrase the feedback is about, or `nil`.
    public var phraseID: UUID?

    /// ``CandidateFeedbackRating/rawValue``.
    public var ratingRaw: String

    /// Content-free reason code, or `nil`.
    public var reasonCode: String?

    /// Creates a row from a value.
    public init(feedback: CandidateFeedback) {
      self.id = feedback.id
      self.createdAt = feedback.createdAt
      self.historyEntryID = feedback.historyEntryID
      self.phraseID = feedback.phraseID
      self.ratingRaw = feedback.rating.rawValue
      self.reasonCode = feedback.reasonCode
    }

    /// The value for this row, or `nil` when `ratingRaw` is not a known
    /// rating.
    public var feedback: CandidateFeedback? {
      guard let rating = CandidateFeedbackRating(rawValue: ratingRaw) else {
        return nil
      }
      return CandidateFeedback(
        id: id,
        createdAt: createdAt,
        historyEntryID: historyEntryID,
        phraseID: phraseID,
        rating: rating,
        reasonCode: reasonCode
      )
    }
  }

  /// Rebuilds model provenance from flat columns. Missing required fields
  /// read as ``UtteranceModelMetadata/notApplicable``, which is what v1 rows
  /// migrated to v2 contain.
  static func modelMetadata(
    id: String?,
    displayName: String?,
    version: String?,
    quantization: String?,
    runtimeIdentifier: String?,
    contextWindowTokens: Int?
  ) -> UtteranceModelMetadata {
    guard let id, let displayName, let version else {
      return .notApplicable
    }
    return .localLLM(
      LLMModelMetadata(
        id: id,
        displayName: displayName,
        version: version,
        quantization: quantization,
        runtimeIdentifier: runtimeIdentifier,
        contextWindowTokens: contextWindowTokens
      )
    )
  }
}
