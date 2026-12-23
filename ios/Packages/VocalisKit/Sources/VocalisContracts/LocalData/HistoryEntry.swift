import Foundation

/// How an utterance was produced. Raw values are persisted and exported;
/// never rename them. Later contract freezes (V3, V4, V6) add model and
/// candidate metadata next to it, not new meanings for these cases.
public enum UtteranceSource: String, Sendable, Hashable, Codable, CaseIterable {
  /// Typed text, spoken as typed or after expansion.
  case text

  /// Speech input (V6).
  case speech

  /// A phrase bank item spoken directly (V3).
  case phraseBank

  /// Brought in by a user-initiated import (V8).
  case imported
}

/// Who said a recorded sentence out loud. Raw values are persisted; never
/// rename them.
///
/// There is no case for another person: their words are never history entries.
public enum UtteranceSpeaker: String, Sendable, Hashable, Codable, CaseIterable {
  /// The app spoke it, or showed or copied it for the user.
  case appVoice

  /// The user said it aloud with their own voice.
  case ownVoice
}

/// What a caller records in history. The repository assigns the ID and, unless
/// ``spokenAt`` is given, the time.
///
/// The V4-T01 expansion fields are optional/defaulted so V2 and V3 call sites
/// are unchanged: `inputText` is the fragment a candidate expanded,
/// `modelMetadata` is model provenance, `isUserAuthored` marks edited or typed
/// text and `styleName` names the active style preset.
public struct HistoryDraft: Hashable, Sendable {
  /// Utterance text as output to the listener, stored exactly as given
  /// (FR-099).
  public var text: String

  /// Language of ``text``.
  public var language: LanguageTag

  /// How the utterance was produced.
  public var source: UtteranceSource

  /// When the utterance was spoken (V3-T01). When set, repositories record it
  /// as ``HistoryEntry/createdAt`` instead of the append time. `nil` (the
  /// default) keeps the V2 behavior: the repository stamps the time.
  public var spokenAt: Date?

  /// Fragment the candidate expanded, or `nil` when the text was not
  /// expanded (V4-T01).
  public var inputText: String?

  /// Model provenance (V4-T01). ``UtteranceModelMetadata/notApplicable``
  /// when no model produced the text.
  public var modelMetadata: UtteranceModelMetadata

  /// Whether the text is the user's own wording, typed or edited (V4-T01).
  public var isUserAuthored: Bool

  /// Style preset name active at generation time, or `nil` (V4-T01).
  public var styleName: String?

  /// Conversation this was said in, or `nil` for a single phrase.
  public var conversationID: UUID?

  /// Who said ``text`` out loud.
  public var speaker: UtteranceSpeaker

  /// The user's own words as the microphone heard them, or `nil` when the
  /// sentence did not start as the user's speech. Never another person's.
  public var heardText: String?

  /// Creates a draft.
  public init(
    text: String,
    language: LanguageTag,
    source: UtteranceSource,
    spokenAt: Date? = nil,
    inputText: String? = nil,
    modelMetadata: UtteranceModelMetadata = .notApplicable,
    isUserAuthored: Bool = false,
    styleName: String? = nil,
    conversationID: UUID? = nil,
    speaker: UtteranceSpeaker = .appVoice,
    heardText: String? = nil
  ) {
    self.text = text
    self.language = language
    self.source = source
    self.spokenAt = spokenAt
    self.inputText = inputText
    self.modelMetadata = modelMetadata
    self.isUserAuthored = isUserAuthored
    self.styleName = styleName
    self.conversationID = conversationID
    self.speaker = speaker
    self.heardText = heardText
  }

  /// Checks the shared input rule (``ContentLimits/validate(_:maximumLength:)``)
  /// for ``text`` and, when present, ``inputText`` and ``heardText``.
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(text)
    if let inputText {
      try ContentLimits.validate(inputText)
    }
    if let heardText {
      try ContentLimits.validate(heardText)
    }
  }
}

/// One recorded utterance (FR-063, FR-064).
///
/// An immutable snapshot. History entries are never edited: they are
/// appended, deleted one at a time, or cleared.
///
/// The V4-T01 expansion fields (`inputText`, `modelMetadata`,
/// `isUserAuthored`, `styleName`) default for entries recorded by V2/V3 code.
/// Decoding a V3 export that lacks them yields the same defaults instead of
/// failing, so old and new entries can be read together.
public struct HistoryEntry: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity, assigned on append.
  public let id: UUID

  /// Utterance text, exactly as output.
  public let text: String

  /// Language of ``text``.
  public let language: LanguageTag

  /// How the utterance was produced.
  public let source: UtteranceSource

  /// When the utterance was recorded (or spoken, when
  /// ``HistoryDraft/spokenAt`` supplied it). Orders the history list.
  public let createdAt: Date

  /// Fragment the candidate expanded, or `nil` (V4-T01).
  public let inputText: String?

  /// Model provenance (V4-T01).
  public let modelMetadata: UtteranceModelMetadata

  /// Whether the text is the user's own wording, typed or edited (V4-T01).
  public let isUserAuthored: Bool

  /// Style preset name active at generation time, or `nil` (V4-T01).
  public let styleName: String?

  /// Conversation this was said in, or `nil` for a single phrase.
  public let conversationID: UUID?

  /// Who said ``text`` out loud.
  public let speaker: UtteranceSpeaker

  /// The user's own words as heard, or `nil`. See
  /// ``HistoryDraft/heardText``.
  public let heardText: String?

  /// Creates a snapshot. Repositories and fixtures use this.
  public init(
    id: UUID,
    text: String,
    language: LanguageTag,
    source: UtteranceSource,
    createdAt: Date,
    inputText: String? = nil,
    modelMetadata: UtteranceModelMetadata = .notApplicable,
    isUserAuthored: Bool = false,
    styleName: String? = nil,
    conversationID: UUID? = nil,
    speaker: UtteranceSpeaker = .appVoice,
    heardText: String? = nil
  ) {
    self.id = id
    self.text = text
    self.language = language
    self.source = source
    self.createdAt = createdAt
    self.inputText = inputText
    self.modelMetadata = modelMetadata
    self.isUserAuthored = isUserAuthored
    self.styleName = styleName
    self.conversationID = conversationID
    self.speaker = speaker
    self.heardText = heardText
  }

  private enum CodingKeys: String, CodingKey {
    case id
    case text
    case language
    case source
    case createdAt
    case inputText
    case modelMetadata
    case isUserAuthored
    case styleName
    case conversationID
    case speaker
    case heardText
  }

  /// Decodes a snapshot, defaulting the V4 and conversation fields when the
  /// payload predates them.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      id: try container.decode(UUID.self, forKey: .id),
      text: try container.decode(String.self, forKey: .text),
      language: try container.decode(LanguageTag.self, forKey: .language),
      source: try container.decode(UtteranceSource.self, forKey: .source),
      createdAt: try container.decode(Date.self, forKey: .createdAt),
      inputText: try container.decodeIfPresent(String.self, forKey: .inputText),
      modelMetadata: try container.decodeIfPresent(
        UtteranceModelMetadata.self, forKey: .modelMetadata) ?? .notApplicable,
      isUserAuthored: try container.decodeIfPresent(Bool.self, forKey: .isUserAuthored) ?? false,
      styleName: try container.decodeIfPresent(String.self, forKey: .styleName),
      conversationID: try container.decodeIfPresent(UUID.self, forKey: .conversationID),
      speaker: try container.decodeIfPresent(UtteranceSpeaker.self, forKey: .speaker)
        ?? .appVoice,
      heardText: try container.decodeIfPresent(String.self, forKey: .heardText)
    )
  }

  /// Encodes every field.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(text, forKey: .text)
    try container.encode(language, forKey: .language)
    try container.encode(source, forKey: .source)
    try container.encode(createdAt, forKey: .createdAt)
    try container.encodeIfPresent(inputText, forKey: .inputText)
    try container.encode(modelMetadata, forKey: .modelMetadata)
    try container.encode(isUserAuthored, forKey: .isUserAuthored)
    try container.encodeIfPresent(styleName, forKey: .styleName)
    try container.encodeIfPresent(conversationID, forKey: .conversationID)
    if speaker != .appVoice {
      try container.encode(speaker, forKey: .speaker)
    }
    try container.encodeIfPresent(heardText, forKey: .heardText)
  }

  /// Entries a repository keeps unless it documents another limit through
  /// ``HistoryRepository/historyRetentionLimit``. Appending beyond the limit
  /// drops the oldest entries in the same write (FR-063).
  public static let defaultRetentionLimit = 1_000

  /// Whether ``text`` matches `query`.
  public func matches(_ query: SearchQuery) -> Bool {
    query.matches(text)
  }

  /// List order of history: newest ``createdAt`` first, ties broken by
  /// ``id`` (`uuidString`, descending) (FR-064).
  public static func precedesInList(_ lhs: HistoryEntry, _ rhs: HistoryEntry) -> Bool {
    if lhs.createdAt != rhs.createdAt {
      return lhs.createdAt > rhs.createdAt
    }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}

/// Which history entries a list or search returns.
public struct HistoryFilter: Hashable, Sendable {
  /// Text search; ``SearchQuery/everything`` returns all.
  public var query: SearchQuery

  /// Creates a filter. The default returns every entry.
  public init(query: SearchQuery = .everything) {
    self.query = query
  }

  /// Every entry.
  public static let all = HistoryFilter()

  /// Whether `entry` passes this filter.
  public func includes(_ entry: HistoryEntry) -> Bool {
    entry.matches(query)
  }
}

/// Result of ``HistoryRepository/appendHistoryEntry(_:)``.
public enum HistoryAppendResult: Hashable, Sendable {
  /// History is on; this entry was stored.
  case recorded(HistoryEntry)

  /// History is off (FR-066). Nothing was stored, buffered or logged.
  case historyDisabled

  /// The stored entry, or `nil` when history is off.
  public var entry: HistoryEntry? {
    switch self {
    case .recorded(let entry):
      return entry
    case .historyDisabled:
      return nil
    }
  }
}
