import Foundation

/// Model provenance recorded with an utterance.
///
/// V3 records direct phrase speaks: no AI model produces the text, so the only
/// frozen value is ``notApplicable``. V4 freezes LLM model metadata and
/// extends this type as an A0 contract change; V3 code must not invent a model
/// identifier or attach fake metadata.
public enum UtteranceModelMetadata: Hashable, Sendable, Codable {
  /// No model produced the utterance (typed text, phrase bank speak or
  /// import).
  case notApplicable
}

/// One spoken utterance to record in history.
///
/// Carries exactly the fields the V3 history wiring contract names:
/// `inputSource`, `selectedText`, `spokenAt` and `modelMetadata`. For a direct
/// phrase-bank speak use ``phraseBank(selectedText:language:spokenAt:)``:
/// `inputSource` is ``UtteranceSource/phraseBank`` and `modelMetadata` is
/// ``UtteranceModelMetadata/notApplicable``. Text is stored verbatim
/// (FR-099); ``validate()`` only rejects invalid values.
public struct SpokenUtterance: Hashable, Sendable {
  /// Text selected and spoken, exactly as sent to TTS (FR-099).
  public var selectedText: String

  /// Language of ``selectedText``.
  public var language: LanguageTag

  /// How the utterance was produced.
  public var inputSource: UtteranceSource

  /// When the user spoke the utterance. Repositories record this as the
  /// history entry's ``HistoryEntry/createdAt``.
  public var spokenAt: Date

  /// Model provenance. Always ``UtteranceModelMetadata/notApplicable`` for V3
  /// direct phrase speaks.
  public var modelMetadata: UtteranceModelMetadata

  /// Creates an utterance to record.
  public init(
    selectedText: String,
    language: LanguageTag,
    inputSource: UtteranceSource,
    spokenAt: Date,
    modelMetadata: UtteranceModelMetadata
  ) {
    self.selectedText = selectedText
    self.language = language
    self.inputSource = inputSource
    self.spokenAt = spokenAt
    self.modelMetadata = modelMetadata
  }

  /// A direct phrase-bank speak: source ``UtteranceSource/phraseBank`` and
  /// model metadata ``UtteranceModelMetadata/notApplicable``.
  public static func phraseBank(
    selectedText: String,
    language: LanguageTag,
    spokenAt: Date
  ) -> SpokenUtterance {
    SpokenUtterance(
      selectedText: selectedText,
      language: language,
      inputSource: .phraseBank,
      spokenAt: spokenAt,
      modelMetadata: .notApplicable
    )
  }

  /// Checks ``selectedText`` against the shared text rule.
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(selectedText)
  }

  /// The repository draft for this utterance, preserving source and
  /// ``spokenAt``.
  ///
  /// `modelMetadata` is not persisted by the V2 history schema; V3 only
  /// records ``UtteranceModelMetadata/notApplicable``, so there is no model
  /// field to store.
  public func historyDraft() -> HistoryDraft {
    HistoryDraft(
      text: selectedText,
      language: language,
      source: inputSource,
      spokenAt: spokenAt
    )
  }
}

/// Records spoken utterances in history (FR-063, FR-067; frozen in V3-T01).
///
/// This is the wiring seam between the output/TTS flow and
/// ``HistoryRepository``. UI and view models depend only on this protocol,
/// never on SwiftData or a concrete persistence type. The production wiring in
/// `VocalisPersistence` (V3-T07) delegates to the app's history repository;
/// `VocalisTestSupport` provides a deterministic fake.
///
/// Rules every conformer follows:
/// - Maps each utterance with ``SpokenUtterance/historyDraft()``: text is
///   `selectedText`, language is `language`, source is `inputSource`, and
///   `spokenAt` becomes `HistoryDraft/spokenAt`, which the repository records
///   as ``HistoryEntry/createdAt``. Direct phrase speaks use source
///   ``UtteranceSource/phraseBank`` and model metadata
///   ``UtteranceModelMetadata/notApplicable``.
/// - Validates through ``SpokenUtterance/validate()`` before writing; a
///   rejected call writes nothing.
/// - Respects the history switch of the same store (FR-066): when history is
///   off, returns ``HistoryAppendResult/historyDisabled`` and stores nothing.
///   No text is buffered, cached or logged (NFR-023).
/// - Atomic and verbatim like ``HistoryRepository``: failures are
///   ``RepositoryError`` values carrying no utterance text.
/// - On success returns the repository's ``HistoryAppendResult``.
public protocol HistoryRecording: AppService {
  /// Records `utterance` in history.
  ///
  /// - Returns: ``HistoryAppendResult/recorded(_:)`` with the stored entry, or
  ///   ``HistoryAppendResult/historyDisabled`` when the history switch is off.
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)`` for invalid text, plus store
  ///   failures from ``HistoryRepository/appendHistoryEntry(_:)``.
  @discardableResult
  func record(_ utterance: SpokenUtterance) async throws(RepositoryError) -> HistoryAppendResult
}

extension HistoryRecording {
  /// Records a direct phrase-bank speak. Convenience for
  /// ``SpokenUtterance/phraseBank(selectedText:language:spokenAt:)``.
  @discardableResult
  public func recordPhraseSpeak(
    selectedText: String,
    language: LanguageTag,
    spokenAt: Date
  ) async throws(RepositoryError) -> HistoryAppendResult {
    try await record(
      .phraseBank(selectedText: selectedText, language: language, spokenAt: spokenAt))
  }
}
