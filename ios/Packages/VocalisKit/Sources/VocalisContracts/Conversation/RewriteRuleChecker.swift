/// A policy that can also trace a rewrite word by word to what was heard. Only
/// rewrites that may be spoken are held to it.
public protocol RewriteContentTracing: Sendable {
  /// `true` when `rewrite` has a word that neither `heard` nor the closed
  /// add-list accounts for.
  func addsContent(_ rewrite: String, heard: String) -> Bool
}

/// The rule check of `17` section 7.2, check 3, over the app's guardrails.
///
/// The strict profile: any finding at all, a warning included, is an issue, so
/// an empty result means every rule passed. Without a policy nothing was
/// checked and the result is never empty.
public struct RewriteRuleChecker: Sendable {
  private let policy: (any GuardrailPolicy)?

  public init(policy: (any GuardrailPolicy)?) {
    self.policy = policy
  }

  /// What the rules found in `rewrite` as a rewording of `heard`.
  public func issues(in rewrite: Candidate, heard: String) -> Set<RewriteRuleIssue> {
    guard let policy else { return [.addedContent] }
    let verdict = policy.validate(rewrite, input: heard)
    var found = Set(verdict.violations.map { Self.issue(for: $0.rule) })
    if !rewrite.isUserAuthored, let tracer = policy as? any RewriteContentTracing,
      tracer.addsContent(rewrite.text, heard: heard)
    {
      found.insert(.addedContent)
    }
    return found
  }

  /// Anything the table does not name as wording is treated as a change of
  /// meaning, which sends the countdown to the user's own words.
  public static func issue(for rule: GuardrailRule) -> RewriteRuleIssue {
    switch rule {
    case .tooLong: .wording
    case .negationLost: .negationChanged
    case .nameLost: .nameChanged
    case .numberLost, .numberAdded: .numberChanged
    case .medicalClaim: .doseOrMedicineChanged
    case .empty: .droppedContent
    case .factAdded, .addedCommitment, .unsafeContent, .malformedOutput: .addedContent
    }
  }
}
