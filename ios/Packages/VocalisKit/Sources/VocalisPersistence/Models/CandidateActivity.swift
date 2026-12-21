import Foundation
import VocalisContracts

/// Content-free summary of one guardrail verdict (V4-T09).
///
/// Carries the severity and the failed rule names only: never candidate or
/// fragment text, so it is safe to persist and to log (NFR-023).
public struct GuardrailSummary: Hashable, Sendable, Codable {
  /// Highest severity found, or `nil` when accepted.
  public var severity: GuardrailSeverity?

  /// Failed rules, in verdict order.
  public var rules: [GuardrailRule]

  /// Creates a summary.
  public init(severity: GuardrailSeverity? = nil, rules: [GuardrailRule] = []) {
    self.severity = severity
    self.rules = rules
  }

  /// Summarizes `verdict` without its (already content-free) payload.
  public init(verdict: GuardrailVerdict) {
    self.init(severity: verdict.severity, rules: verdict.rules)
  }

  /// `true` when there is no severity and no rule.
  public var isAccepted: Bool {
    severity == nil && rules.isEmpty
  }
}

/// One content-free audit record of a model action (V4-T09).
///
/// Records the selected model's provenance, time, outcome, optional failure
/// code, the candidate's rank and edited flag, and the guardrail summary.
/// It never carries candidate or fragment text; construct it from a
/// ``CandidateSelection`` with
/// ``init(id:occurredAt:historyEntryID:selection:outcome:failureCode:)``,
/// which copies metadata only (NFR-023).
public struct ExpansionActivity: Identifiable, Hashable, Sendable, Codable {
  /// What the model action did.
  public enum Outcome: String, Hashable, Sendable, Codable, CaseIterable {
    /// The candidate was recorded in history.
    case recorded

    /// History was off, so nothing was recorded.
    case historyDisabled

    /// Generation, validation or saving failed.
    case failed
  }

  /// Stable identity.
  public let id: UUID

  /// When the action happened.
  public var occurredAt: Date

  /// History entry the action produced, when any.
  public var historyEntryID: UUID?

  /// Model that produced the candidate, or `nil`.
  public var modelMetadata: LLMModelMetadata?

  /// What happened.
  public var outcome: Outcome

  /// Content-free failure code (for example ``LLMError/code``), or `nil`.
  public var failureCode: String?

  /// 1-based rank of the candidate, or `nil`.
  public var candidateRank: Int?

  /// Whether the candidate was edited.
  public var isEdited: Bool

  /// Guardrail verdict summary, or `nil` when not checked.
  public var guardrailSummary: GuardrailSummary?

  /// Creates an activity.
  public init(
    id: UUID = UUID(),
    occurredAt: Date,
    historyEntryID: UUID? = nil,
    modelMetadata: LLMModelMetadata? = nil,
    outcome: Outcome,
    failureCode: String? = nil,
    candidateRank: Int? = nil,
    isEdited: Bool = false,
    guardrailSummary: GuardrailSummary? = nil
  ) {
    self.id = id
    self.occurredAt = occurredAt
    self.historyEntryID = historyEntryID
    self.modelMetadata = modelMetadata
    self.outcome = outcome
    self.failureCode = failureCode
    self.candidateRank = candidateRank
    self.isEdited = isEdited
    self.guardrailSummary = guardrailSummary
  }

  /// Creates an activity from `selection`, copying metadata only: rank,
  /// edited flag, model provenance and guardrail summary. The candidate and
  /// fragment text are never copied.
  public init(
    id: UUID = UUID(),
    occurredAt: Date,
    historyEntryID: UUID? = nil,
    selection: CandidateSelection,
    outcome: Outcome,
    failureCode: String? = nil
  ) {
    self.init(
      id: id,
      occurredAt: occurredAt,
      historyEntryID: historyEntryID,
      modelMetadata: selection.candidate.modelMetadata,
      outcome: outcome,
      failureCode: failureCode,
      candidateRank: selection.candidate.rank,
      isEdited: selection.candidate.isEdited,
      guardrailSummary: selection.candidate.guardrailStatus.map(GuardrailSummary.init)
    )
  }

  /// Newest ``occurredAt`` first, ties broken by ``id`` (`uuidString`,
  /// descending).
  public static func precedesInList(_ lhs: ExpansionActivity, _ rhs: ExpansionActivity) -> Bool {
    if lhs.occurredAt != rhs.occurredAt {
      return lhs.occurredAt > rhs.occurredAt
    }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}

/// How useful a saved candidate was (V4-T09). The feedback UI is V5.
public enum CandidateFeedbackRating: String, Hashable, Sendable, Codable, CaseIterable {
  /// The candidate was useful.
  case helpful

  /// The candidate was not useful.
  case notHelpful
}

/// One local feedback record for a saved candidate or phrase (V4-T09).
///
/// References the history entry or phrase by ID and stores a rating and an
/// optional content-free reason code. It never carries user text.
public struct CandidateFeedback: Identifiable, Hashable, Sendable, Codable {
  /// Stable identity.
  public let id: UUID

  /// When the feedback was recorded.
  public var createdAt: Date

  /// History entry the feedback is about, or `nil`.
  public var historyEntryID: UUID?

  /// Phrase the feedback is about, or `nil`.
  public var phraseID: UUID?

  /// How useful the result was.
  public var rating: CandidateFeedbackRating

  /// Content-free reason code, or `nil`.
  public var reasonCode: String?

  /// Creates feedback.
  public init(
    id: UUID = UUID(),
    createdAt: Date,
    historyEntryID: UUID? = nil,
    phraseID: UUID? = nil,
    rating: CandidateFeedbackRating,
    reasonCode: String? = nil
  ) {
    self.id = id
    self.createdAt = createdAt
    self.historyEntryID = historyEntryID
    self.phraseID = phraseID
    self.rating = rating
    self.reasonCode = reasonCode
  }

  /// Newest ``createdAt`` first, ties broken by ``id`` (`uuidString`,
  /// descending).
  public static func precedesInList(_ lhs: CandidateFeedback, _ rhs: CandidateFeedback) -> Bool {
    if lhs.createdAt != rhs.createdAt {
      return lhs.createdAt > rhs.createdAt
    }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}
