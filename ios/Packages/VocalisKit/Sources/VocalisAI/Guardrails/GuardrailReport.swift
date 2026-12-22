import VocalisContracts

/// How a caller should treat a checked candidate (V4-T05).
public enum GuardrailDisposition: String, Hashable, Sendable, CaseIterable {
  /// No violations; the candidate may be shown.
  case accepted

  /// Warnings only; the candidate may be shown with a hint.
  case flagged

  /// Error or blocking violations; the candidate must not be offered as-is.
  case rejected
}

/// Content-free measurements of one guardrail check (V4-T05).
///
/// Every field is a count or a ratio, never candidate or fragment text, so a
/// report is safe for diagnostics (NFR-023).
public struct GuardrailMetrics: Hashable, Sendable {
  /// Length of the candidate after whitespace normalization, in characters.
  public var candidateCharacterCount: Int

  /// Distinct content words in the fragment.
  public var contentWordCount: Int

  /// Fragment content words that also appear in the candidate.
  public var retainedContentWordCount: Int

  /// Candidate content words that do not appear in the fragment.
  public var addedContentWordCount: Int

  /// ``retainedContentWordCount`` over ``contentWordCount``, from 0 to 1.
  /// One when the fragment has no content words.
  public var contentWordRetention: Double

  /// Metrics for text that was not checked at all.
  public static let passthrough = GuardrailMetrics(
    candidateCharacterCount: 0,
    contentWordCount: 0,
    retainedContentWordCount: 0,
    addedContentWordCount: 0,
    contentWordRetention: 1
  )

  /// Creates metrics.
  public init(
    candidateCharacterCount: Int,
    contentWordCount: Int,
    retainedContentWordCount: Int,
    addedContentWordCount: Int,
    contentWordRetention: Double
  ) {
    self.candidateCharacterCount = candidateCharacterCount
    self.contentWordCount = contentWordCount
    self.retainedContentWordCount = retainedContentWordCount
    self.addedContentWordCount = addedContentWordCount
    self.contentWordRetention = contentWordRetention
  }
}

/// Verdict plus metrics of one guardrail check (V4-T05).
///
/// ``verdict`` is what the frozen ``GuardrailPolicy`` contract returns;
/// ``metrics`` and ``meetsRetentionThreshold`` are diagnostics for the golden
/// evaluation and tests. No field carries text.
public struct GuardrailReport: Hashable, Sendable {
  /// Violations found, in the order the policy reports them.
  public var verdict: GuardrailVerdict

  /// Content-free measurements of the check.
  public var metrics: GuardrailMetrics

  /// Whether ``GuardrailMetrics/contentWordRetention`` reached the policy's
  /// configured threshold.
  public var meetsRetentionThreshold: Bool

  /// Creates a report.
  public init(
    verdict: GuardrailVerdict,
    metrics: GuardrailMetrics,
    meetsRetentionThreshold: Bool
  ) {
    self.verdict = verdict
    self.metrics = metrics
    self.meetsRetentionThreshold = meetsRetentionThreshold
  }

  /// What a caller should do with the candidate.
  public var disposition: GuardrailDisposition {
    if verdict.isRejected {
      return .rejected
    }
    return verdict.isAccepted ? .accepted : .flagged
  }
}

extension GuardrailVerdict {
  /// What a caller should do with the candidate.
  public var disposition: GuardrailDisposition {
    if isRejected {
      return .rejected
    }
    return isAccepted ? .accepted : .flagged
  }

  /// Content-free diagnostic code list, for example
  /// `["negationLost:error", "numberAdded:error"]`.
  public var diagnosticSummary: String {
    violations.map { "\($0.rule.rawValue):\($0.severity.rawValue)" }
      .joined(separator: ",")
  }
}
