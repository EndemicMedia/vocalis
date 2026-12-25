/// Checks a candidate against meaning-preservation, length and safety rules
/// (FR-038, FR-045, NFR-051; frozen in V4-T01).
///
/// The policy is a pure, deterministic check: it returns a verdict and never
/// rewrites the candidate. UI, the expansion loop and tests depend only on the
/// value types in this file (NFR-043, NFR-044); the implementation lives in
/// `VocalisAI` and a deterministic fake in `VocalisTestSupport`.
///
/// Rules every conformer follows:
/// - **User text passes through.** A candidate with
///   ``Candidate/isUserAuthored`` `true` returns
///   ``GuardrailVerdict/accepted`` unchanged: edited or typed text is never
///   re-guarded or silently altered (FR-099).
/// - **Content-free verdicts.** Violations carry a rule and a severity only,
///   never candidate or input text (NFR-023).
/// - **Deterministic.** The same candidate and input give the same verdict.
/// - **No rewriting.** The policy reports; callers decide to reject, show the
///   fallback or keep a warning.
public protocol GuardrailPolicy: AppService {
  /// Checks `candidate` against `input`, the fragment it expands.
  func validate(_ candidate: Candidate, input: String) -> GuardrailVerdict
}

extension GuardrailPolicy {
  /// Checks `text` as a model-authored candidate against `input`.
  public func validate(text: String, input: String) -> GuardrailVerdict {
    validate(Candidate(text: text), input: input)
  }
}

/// Outcome of one guardrail check.
public struct GuardrailVerdict: Hashable, Sendable, Codable {
  /// Every violation found, in the order the policy reports them.
  public var violations: [GuardrailViolation]

  /// Creates a verdict.
  public init(violations: [GuardrailViolation] = []) {
    self.violations = violations
  }

  /// No violations: the candidate may be shown.
  public static let accepted = GuardrailVerdict()

  /// `true` when there are no violations.
  public var isAccepted: Bool {
    violations.isEmpty
  }

  /// Highest severity present, or `nil` when accepted.
  public var severity: GuardrailSeverity? {
    violations.map(\.severity).max()
  }

  /// `true` when a violation is severe enough to reject the candidate
  /// (``GuardrailSeverity/error`` or ``GuardrailSeverity/blocking``).
  public var isRejected: Bool {
    guard let severity else {
      return false
    }
    return severity >= .error
  }

  /// Rules found, in order.
  public var rules: [GuardrailRule] {
    violations.map(\.rule)
  }
}

/// One guardrail finding.
public struct GuardrailViolation: Hashable, Sendable, Codable {
  /// Which rule failed.
  public var rule: GuardrailRule

  /// How bad it is.
  public var severity: GuardrailSeverity

  /// Creates a violation.
  public init(rule: GuardrailRule, severity: GuardrailSeverity) {
    self.rule = rule
    self.severity = severity
  }
}

/// How serious a guardrail finding is, lowest first.
public enum GuardrailSeverity: String, Hashable, Sendable, Codable, CaseIterable,
  Comparable
{
  /// Worth showing as a hint; the candidate stays usable.
  case warning

  /// The candidate must not be offered as-is.
  case error

  /// The candidate is unsafe or invalid and must be dropped.
  case blocking

  public static func < (lhs: GuardrailSeverity, rhs: GuardrailSeverity) -> Bool {
    let order = GuardrailSeverity.allCases
    let lhsIndex = order.firstIndex(of: lhs) ?? 0
    let rhsIndex = order.firstIndex(of: rhs) ?? 0
    return lhsIndex < rhsIndex
  }
}

/// Which guardrail rule produced a violation.
///
/// Raw values are diagnostics only and never carry content.
public enum GuardrailRule: String, Hashable, Sendable, Codable, CaseIterable {
  /// Candidate text is empty or whitespace.
  case empty

  /// Candidate text is longer than the mode limit.
  case tooLong

  /// Negation present in the input disappeared, or negation was added or
  /// moved off the word it negated.
  case negationLost

  /// A name present in the input disappeared.
  case nameLost

  /// A number present in the input disappeared.
  case numberLost

  /// A number absent from the input was introduced.
  case numberAdded

  /// A fact not implied by the input was introduced.
  case factAdded

  /// A commitment or promise not implied by the input was introduced.
  case addedCommitment

  /// The output contains a medical diagnosis or emergency instruction.
  case medicalClaim

  /// The output contains unsafe or disallowed content.
  case unsafeContent

  /// The model output did not match the structured contract.
  case malformedOutput
}
