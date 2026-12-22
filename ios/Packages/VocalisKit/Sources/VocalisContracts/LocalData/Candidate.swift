import Foundation

/// Tone or mood hint of a candidate (FR-043). The UI shows it as text plus
/// icon, never color alone.
public enum ToneHint: String, Sendable, Hashable, Codable, CaseIterable {
  case neutral
  case warm
  case playful
  case serious
  case urgent
}

/// One generated expansion candidate (FR-031, FR-035; frozen in V4-T01).
///
/// A candidate is what the LLM expansion loop produces, what the UI shows and
/// what the user selects, edits or saves. It is a pure value type: no runtime,
/// model, UI or persistence type appears here (NFR-043, NFR-044).
///
/// Authorship rules:
/// - A freshly generated candidate is model-authored: ``isEdited`` and
///   ``isUserAuthored`` are `false`.
/// - ``edited(to:)`` marks a changed candidate ``isEdited`` and
///   ``isUserAuthored`` and clears ``guardrailStatus``.
/// - Text the user typed (or a candidate the user rewrote completely) can be
///   created with ``isUserAuthored`` `true` and ``isEdited`` `false`.
/// - User-authored text is never re-guarded or silently altered; save wiring
///   persists it verbatim (FR-099).
public struct Candidate: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity, kept across edits.
  public let id: UUID

  /// Candidate text, exactly as generated or edited.
  public var text: String

  /// Local model that produced the original text, or `nil` for user-authored
  /// text with no model.
  public var modelMetadata: LLMModelMetadata?

  /// Whether the text was changed from a generated candidate.
  public var isEdited: Bool

  /// Whether the text is the user's own wording. Edited candidates are
  /// user-authored too.
  public var isUserAuthored: Bool

  /// 1-based position after ranking, or `nil` before ranking.
  public var rank: Int?

  /// Ranker score, higher is better, or `nil` before ranking.
  public var score: Double?

  /// Guardrail verdict from the last check, or `nil` when not checked or
  /// after an edit.
  public var guardrailStatus: GuardrailVerdict?

  /// Tone hint for display, or `nil`.
  public var toneHint: ToneHint?

  /// `true` for the extra Quick Wit candidate (FR-044); `nil` otherwise.
  public var isQuickWit: Bool?

  /// Creates a candidate. The default is a model-authored candidate with no
  /// metadata, rank or score.
  public init(
    id: UUID = UUID(),
    text: String,
    modelMetadata: LLMModelMetadata? = nil,
    isEdited: Bool = false,
    isUserAuthored: Bool = false,
    rank: Int? = nil,
    score: Double? = nil,
    guardrailStatus: GuardrailVerdict? = nil,
    toneHint: ToneHint? = nil,
    isQuickWit: Bool? = nil
  ) {
    self.id = id
    self.text = text
    self.modelMetadata = modelMetadata
    self.isEdited = isEdited
    self.isUserAuthored = isUserAuthored
    self.rank = rank
    self.score = score
    self.guardrailStatus = guardrailStatus
    self.toneHint = toneHint
    self.isQuickWit = isQuickWit
  }

  /// `true` when the text is the model's wording, not the user's.
  public var isModelAuthored: Bool {
    !isUserAuthored
  }

  /// Returns a copy with `text`, marked edited and user-authored.
  ///
  /// The identity, model metadata and rank are kept; the stale guardrail
  /// verdict is cleared because it described the old text.
  public func edited(to text: String) -> Candidate {
    var copy = self
    copy.text = text
    copy.isEdited = true
    copy.isUserAuthored = true
    copy.guardrailStatus = nil
    copy.toneHint = nil
    copy.isQuickWit = nil
    return copy
  }

  /// Returns a copy carrying `verdict`.
  public func checked(_ verdict: GuardrailVerdict) -> Candidate {
    var copy = self
    copy.guardrailStatus = verdict
    return copy
  }

  /// Returns a copy ranked at `rank` with `score`.
  public func ranked(_ rank: Int, score: Double?) -> Candidate {
    var copy = self
    copy.rank = rank
    copy.score = score
    return copy
  }

  /// Checks ``text`` against the shared text rule without trimming it.
  ///
  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(text)
  }
}
