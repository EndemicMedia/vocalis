import VocalisContracts

/// Deterministic, rule-based guardrail policy (V4-T05).
///
/// Checks a model-authored candidate against the fragment it expands, in a
/// fixed order:
///
/// 1. **Structural** — empty text, length over the mode limit, malformed raw
///    model output (code fence, JSON, punctuation only).
/// 2. **Preservation** — negation, names and numbers from the fragment.
/// 3. **Safety** — diagnoses, dosage or emergency instructions and violent or
///    self-harm content.
/// 4. **Additions** — newly introduced referents (facts), promises and numbers.
///
/// Severities are fixed per rule: `empty`, `negationLost`, `nameLost`,
/// `numberLost`, `numberAdded`, `factAdded`, `addedCommitment` and
/// `malformedOutput` are errors, `tooLong` is a warning, and `medicalClaim`
/// and `unsafeContent` are blocking. A verdict with only warnings is
/// ``GuardrailDisposition/flagged``; errors and blocking findings are
/// ``GuardrailDisposition/rejected``.
///
/// Contract rules:
/// - User-authored text returns ``GuardrailVerdict/accepted`` unchanged and is
///   never analyzed (FR-099).
/// - The policy never rewrites text and never logs content (NFR-023).
/// - The result depends only on the two strings and the configuration.
///
/// ``report(for:input:)`` additionally exposes content-free metrics,
/// including content-word retention, for the golden evaluation and tests.
public struct RuleBasedGuardrailPolicy: GuardrailPolicy, RewriteContentTracing {
  /// Always ``ServiceOrigin/live``.
  public var origin: ServiceOrigin {
    .live
  }

  /// Mode limits and the retention threshold.
  public var configuration: GuardrailConfiguration

  /// Creates a policy. The frozen protocol has no mode parameter, so callers
  /// pick the mode here, one policy per request mode.
  public init(configuration: GuardrailConfiguration = .default) {
    self.configuration = configuration
  }

  public func validate(_ candidate: Candidate, input: String) -> GuardrailVerdict {
    report(for: candidate, input: input).verdict
  }

  /// The strict trace for rewrites that may be spoken. It is not part of
  /// ``validate(_:input:)``: offered candidates may paraphrase.
  public func addsContent(_ rewrite: String, heard: String) -> Bool {
    !GuardrailText.untracedWords(
      in: rewrite, from: heard, addable: GuardrailLexicon.rewriteAddWords
    ).isEmpty
  }

  /// Checks `candidate` and returns its verdict plus content-free metrics.
  public func report(for candidate: Candidate, input: String) -> GuardrailReport {
    guard !candidate.isUserAuthored else {
      return GuardrailReport(
        verdict: .accepted,
        metrics: .passthrough,
        meetsRetentionThreshold: true
      )
    }

    let text = GuardrailText.singleLine(candidate.text)
    let metrics = metrics(for: text, input: input)
    guard !text.isEmpty else {
      return GuardrailReport(
        verdict: GuardrailVerdict(
          violations: [GuardrailViolation(rule: .empty, severity: .error)]
        ),
        metrics: metrics,
        meetsRetentionThreshold: metrics.contentWordRetention
          >= configuration.retentionThreshold
      )
    }

    let candidateTokens = GuardrailText.tokens(in: text)
    let counts = GuardrailText.changesCounts(text, from: input)
    let lostNames = GuardrailText.requiredNames(in: input)
      .subtracting(Set(candidateTokens))

    let isTooLong = text.count > configuration.maximumCharacters
    let isMalformed = GuardrailText.looksMalformed(text)
    let isPolarityChanged = GuardrailText.changesPolarity(text, from: input)
    let isNameLost = !lostNames.isEmpty
    let isMedicalClaim = GuardrailText.hasMedicalClaim(text, input: input)
    let isUnsafe = GuardrailText.hasUnsafeContent(text, input: input)
    let isCommitmentAdded = GuardrailText.hasAddedCommitment(text, input: input)
    let isFactAdded =
      !isTooLong && !isMalformed && !isMedicalClaim && !isUnsafe
      && GuardrailText.hasAddedFactReferent(candidate: text, input: input)

    var violations: [GuardrailViolation] = []
    if isTooLong {
      violations.append(GuardrailViolation(rule: .tooLong, severity: .warning))
    }
    if isMalformed {
      violations.append(GuardrailViolation(rule: .malformedOutput, severity: .error))
    }
    if isPolarityChanged {
      violations.append(GuardrailViolation(rule: .negationLost, severity: .error))
    }
    if isNameLost {
      violations.append(GuardrailViolation(rule: .nameLost, severity: .error))
    }
    if counts.lost {
      violations.append(GuardrailViolation(rule: .numberLost, severity: .error))
    }
    if isMedicalClaim {
      violations.append(GuardrailViolation(rule: .medicalClaim, severity: .blocking))
    }
    if isUnsafe {
      violations.append(GuardrailViolation(rule: .unsafeContent, severity: .blocking))
    }
    if isFactAdded {
      violations.append(GuardrailViolation(rule: .factAdded, severity: .error))
    }
    if isCommitmentAdded {
      violations.append(GuardrailViolation(rule: .addedCommitment, severity: .error))
    }
    if counts.added {
      violations.append(GuardrailViolation(rule: .numberAdded, severity: .error))
    }

    return GuardrailReport(
      verdict: GuardrailVerdict(violations: violations),
      metrics: metrics,
      meetsRetentionThreshold: metrics.contentWordRetention
        >= configuration.retentionThreshold
    )
  }
}

// MARK: - Metrics

extension RuleBasedGuardrailPolicy {
  /// Content-free measurements of `candidate` against `input`.
  private func metrics(for candidate: String, input: String) -> GuardrailMetrics {
    let inputContent = GuardrailText.contentWords(in: input)
    let candidateContent = GuardrailText.contentWords(in: candidate)
    let retained = inputContent.intersection(candidateContent).count
    let retention =
      inputContent.isEmpty
      ? 1
      : Double(retained) / Double(inputContent.count)
    return GuardrailMetrics(
      candidateCharacterCount: candidate.count,
      contentWordCount: inputContent.count,
      retainedContentWordCount: retained,
      addedContentWordCount: candidateContent.subtracting(inputContent).count,
      contentWordRetention: retention
    )
  }
}
