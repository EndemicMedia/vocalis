#if DEBUG
  import VocalisContracts

  /// Deterministic fake for the ``GuardrailPolicy`` contract (V4-T01).
  ///
  /// Returns a scripted verdict by candidate text, or ``defaultVerdict``. By
  /// default it models the contract's passthrough rule: a user-authored
  /// candidate is always accepted, whatever the script says.
  public struct FakeGuardrailPolicy: GuardrailPolicy {
    /// Always ``ServiceOrigin/fake``.
    public var origin: ServiceOrigin {
      .fake
    }

    /// Verdict for text with no scripted entry.
    public var defaultVerdict: GuardrailVerdict

    /// Scripted verdicts keyed by exact candidate text.
    public var verdictsByText: [String: GuardrailVerdict]

    /// Whether user-authored candidates bypass the script and are accepted.
    public var passesUserAuthoredText: Bool

    /// Creates the fake.
    public init(
      defaultVerdict: GuardrailVerdict = .accepted,
      verdictsByText: [String: GuardrailVerdict] = [:],
      passesUserAuthoredText: Bool = true
    ) {
      self.defaultVerdict = defaultVerdict
      self.verdictsByText = verdictsByText
      self.passesUserAuthoredText = passesUserAuthoredText
    }

    public func validate(_ candidate: Candidate, input: String) -> GuardrailVerdict {
      if passesUserAuthoredText && candidate.isUserAuthored {
        return .accepted
      }
      return verdictsByText[candidate.text] ?? defaultVerdict
    }
  }
#endif
