import Foundation

/// One selected candidate on its way to history and the phrase bank
/// (FR-035, FR-063, FR-067; frozen in V4-T01).
///
/// Carries everything the save wiring needs and nothing concrete: no SwiftData,
/// no model runtime and no UI type (NFR-043, NFR-044). The selected candidate's
/// text is stored verbatim; edits are persisted as user-authored and never
/// silently altered (FR-099).
public struct CandidateSelection: Hashable, Sendable {
  /// The selected (possibly edited) candidate.
  public var candidate: Candidate

  /// The fragment the candidate expands, stored with the history entry.
  public var inputText: String

  /// Language of the candidate and the fragment.
  public var language: LanguageTag

  /// How the fragment was produced; ``UtteranceSource/text`` for typed input.
  public var inputSource: UtteranceSource

  /// Style preset name active at generation time, or `nil`.
  public var styleName: String?

  /// When the user selected or spoke the candidate.
  public var spokenAt: Date

  /// Conversation the sentence is said in, or `nil`.
  public var conversationID: UUID?

  /// Who says the sentence out loud.
  public var speaker: UtteranceSpeaker

  /// The user's own words as heard, or `nil`.
  public var heardText: String?

  /// Creates a selection.
  public init(
    candidate: Candidate,
    inputText: String,
    language: LanguageTag,
    inputSource: UtteranceSource = .text,
    styleName: String? = nil,
    spokenAt: Date,
    conversationID: UUID? = nil,
    speaker: UtteranceSpeaker = .appVoice,
    heardText: String? = nil
  ) {
    self.candidate = candidate
    self.inputText = inputText
    self.language = language
    self.inputSource = inputSource
    self.styleName = styleName
    self.spokenAt = spokenAt
    self.conversationID = conversationID
    self.speaker = speaker
    self.heardText = heardText
  }

  /// Checks the candidate text and the stored fragment without trimming
  /// either.
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try candidate.validate()
    try ContentLimits.validate(inputText)
    if let heardText {
      try ContentLimits.validate(heardText)
    }
  }

  /// The utterance to record: selected text, source, time, model provenance
  /// and expansion metadata.
  public func spokenUtterance() -> SpokenUtterance {
    SpokenUtterance(
      selectedText: candidate.text,
      language: language,
      inputSource: inputSource,
      spokenAt: spokenAt,
      modelMetadata: candidate.modelMetadata.map(UtteranceModelMetadata.localLLM)
        ?? .notApplicable,
      inputText: inputText,
      styleName: styleName,
      isUserAuthored: candidate.isUserAuthored,
      conversationID: conversationID,
      speaker: speaker,
      heardText: heardText
    )
  }

  /// The repository draft for this selection, preserving every field of
  /// ``spokenUtterance()``.
  public func historyDraft() -> HistoryDraft {
    spokenUtterance().historyDraft()
  }

  /// The phrase-bank content for this selection.
  public func phraseContent() -> PhraseContent {
    PhraseContent(text: candidate.text, language: language)
  }
}

/// Save wiring for selected candidates: history plus phrase bank
/// (FR-035, FR-063, FR-067, FR-100; frozen in V4-T01).
///
/// This is the seam between the candidate UI and persistence. UI and view
/// models depend only on this protocol, never on SwiftData or a concrete
/// repository (NFR-043, NFR-044). `VocalisPersistence` implements it over the
/// app's ``HistoryRecording`` and ``PhraseRepository``; `VocalisTestSupport`
/// provides a deterministic fake.
///
/// Rules every conformer follows:
/// - **Validate first.** ``CandidateSelection/validate()`` runs before any
///   write; a rejected call writes nothing.
/// - **Verbatim and atomic.** Text is stored exactly as selected (FR-099);
///   each call applies completely or throws a ``RepositoryError`` (NFR-014).
/// - **User-authored stays user-authored.** ``Candidate/isUserAuthored`` and
///   the edit provenance reach the history entry unchanged.
/// - **Phrase source.** Saved candidates use ``PhraseSaveSource``
///   (``PhraseSource/savedFromUtterance``), like other utterances saved from
///   history; the history entry stays.
/// - **Content-free errors and logs.** No candidate or fragment text reaches
///   logs (NFR-023).
public protocol CandidateSaving: AppService {
  /// Records the selection in history.
  ///
  /// - Returns: ``HistoryAppendResult/recorded(_:)`` with the stored entry, or
  ///   ``HistoryAppendResult/historyDisabled`` when the history switch is off.
  @discardableResult
  func recordInHistory(_ selection: CandidateSelection) async throws(RepositoryError)
    -> HistoryAppendResult

  /// Saves the selection as a phrase-bank item.
  @discardableResult
  func saveAsPhrase(_ selection: CandidateSelection, isFavorite: Bool) async throws(RepositoryError)
    -> PhraseItem
}

extension CandidateSaving {
  /// Saves the selection as a non-favorite phrase.
  @discardableResult
  public func saveAsPhrase(_ selection: CandidateSelection) async throws(RepositoryError)
    -> PhraseItem
  {
    try await saveAsPhrase(selection, isFavorite: false)
  }
}

extension HistoryRecording {
  /// Records a selected candidate through the V3 history seam
  /// (FR-063, FR-067).
  @discardableResult
  public func record(_ selection: CandidateSelection) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    try await record(selection.spokenUtterance())
  }
}

extension PhraseRepository {
  /// Saves a selected candidate as a phrase with source
  /// ``PhraseSource/savedFromUtterance`` (FR-067).
  @discardableResult
  public func savePhrase(
    from selection: CandidateSelection,
    isFavorite: Bool = false
  ) async throws(RepositoryError) -> PhraseItem {
    try await addPhrase(
      selection.phraseContent(),
      source: PhraseSaveSource.savedFromUtterance,
      isFavorite: isFavorite
    )
  }
}
