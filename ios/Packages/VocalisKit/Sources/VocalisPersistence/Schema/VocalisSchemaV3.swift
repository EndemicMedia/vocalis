import Foundation
import SwiftData
import VocalisContracts

/// Version 3 of the Vocalis store schema: conversations (NFR-046).
///
/// Adds ``ConversationRecord`` and three optional history columns, so v2 rows
/// migrate as single phrases spoken by the app. Unchanged models are the v2
/// types. Never edit this type once shipped; a further change adds v4.
public enum VocalisSchemaV3: VersionedSchema {
  /// Version 3, written as `DataSchemaVersion(rawValue: 3)` in the stamp.
  public static let versionIdentifier = Schema.Version(3, 0, 0)

  /// Every model in v3.
  public static var models: [any PersistentModel.Type] {
    [
      VocalisSchemaV2.PhraseRecord.self,
      HistoryRecord.self,
      VocalisSchemaV2.SettingsRecord.self,
      VocalisSchemaV2.SchemaVersionRecord.self,
      VocalisSchemaV2.ExpansionActivityRecord.self,
      VocalisSchemaV2.CandidateFeedbackRecord.self,
      ConversationRecord.self,
    ]
  }

  /// One recorded utterance row (FR-063), with the conversation fields of v3.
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

    /// Conversation this was said in, or `nil`. New in v3.
    public var conversationID: UUID?

    /// ``UtteranceSpeaker/rawValue``. `nil` in migrated rows, which read as
    /// ``UtteranceSpeaker/appVoice``. New in v3.
    public var speakerRaw: String?

    /// The user's own words as heard, or `nil`. New in v3.
    public var heardText: String?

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
      self.conversationID = entry.conversationID
      self.speakerRaw = entry.speaker.rawValue
      self.heardText = entry.heardText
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
    /// is not a valid language tag, utterance source or speaker.
    public var historyEntry: HistoryEntry? {
      guard let language = LanguageTag(rawValue: languageRaw),
        let source = UtteranceSource(rawValue: sourceRaw),
        let speaker = UtteranceSpeaker(rawValue: speakerRaw ?? UtteranceSpeaker.appVoice.rawValue)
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
        styleName: styleName,
        conversationID: conversationID,
        speaker: speaker,
        heardText: heardText
      )
    }
  }

  /// One conversation. The summary is the only trace of another person's
  /// words.
  @Model
  public final class ConversationRecord {
    /// Stable identity, from ``Conversation/id``.
    @Attribute(.unique) public var id: UUID

    public var title: String?
    public var partnerLabel: String?
    public var startedAt: Date
    public var endedAt: Date?

    /// JSON of ``ConversationSummary``, or `nil` when there is none.
    public var summaryData: Data?

    /// Creates a row from a contract value.
    public init(conversation: Conversation) throws {
      self.id = conversation.id
      self.title = conversation.title
      self.partnerLabel = conversation.partnerLabel
      self.startedAt = conversation.startedAt
      self.endedAt = conversation.endedAt
      self.summaryData = try conversation.summary.map { try JSONEncoder().encode($0) }
    }

    /// The contract value, or `nil` when the stored summary cannot be read.
    public var conversation: Conversation? {
      var summary: ConversationSummary?
      if let summaryData {
        guard let decoded = try? JSONDecoder().decode(ConversationSummary.self, from: summaryData)
        else {
          return nil
        }
        summary = decoded
      }
      return Conversation(
        id: id,
        title: title,
        partnerLabel: partnerLabel,
        startedAt: startedAt,
        endedAt: endedAt,
        summary: summary
      )
    }
  }
}
