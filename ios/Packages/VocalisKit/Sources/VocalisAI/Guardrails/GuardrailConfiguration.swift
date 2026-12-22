/// Conversational mode a guardrail check is tuned for (V4-T05).
///
/// Mirrors ``ExpansionPromptMode``. The frozen ``GuardrailPolicy`` contract has
/// no mode parameter, so the mode is fixed when the policy is created and the
/// expansion loop uses one policy per request mode.
public enum GuardrailMode: String, Hashable, Sendable, CaseIterable {
  /// Natural, complete sentence.
  case standard

  /// One short, direct sentence with no decoration.
  case urgent
}

/// Bounds and thresholds of ``RuleBasedGuardrailPolicy`` (V4-T05).
///
/// The per-mode limits are deliberately smaller than the shared
/// ``ContentLimits/maximumTextLength`` storage limit: they describe what is
/// usable as a spoken expansion, not what the database can hold.
public struct GuardrailConfiguration: Hashable, Sendable {
  /// Default standard-mode candidate limit, in characters.
  public static let defaultStandardMaximumCharacters = 140

  /// Default urgent-mode candidate limit, in characters.
  public static let defaultUrgentMaximumCharacters = 80

  /// Default share of the fragment's content words a candidate must keep.
  public static let defaultMinimumContentWordRetention = 0.9

  /// Mode this configuration is tuned for.
  public var mode: GuardrailMode

  /// Longest accepted standard-mode candidate, in characters.
  public var standardMaximumCharacters: Int

  /// Longest accepted urgent-mode candidate, in characters.
  public var urgentMaximumCharacters: Int

  /// Share of the fragment's content words a candidate should keep for the
  /// meaning-preservation evaluation to pass.
  public var minimumContentWordRetention: Double

  /// Creates a configuration. Values are clamped when read, so a caller
  /// cannot disable the length check with a negative limit.
  public init(
    mode: GuardrailMode = .standard,
    standardMaximumCharacters: Int = GuardrailConfiguration.defaultStandardMaximumCharacters,
    urgentMaximumCharacters: Int = GuardrailConfiguration.defaultUrgentMaximumCharacters,
    minimumContentWordRetention: Double =
      GuardrailConfiguration.defaultMinimumContentWordRetention
  ) {
    self.mode = mode
    self.standardMaximumCharacters = standardMaximumCharacters
    self.urgentMaximumCharacters = urgentMaximumCharacters
    self.minimumContentWordRetention = minimumContentWordRetention
  }

  /// The default: standard mode, 140/80 character limits, 90% retention.
  public static let `default` = GuardrailConfiguration()

  /// Standard-mode configuration.
  public static let standard = GuardrailConfiguration(mode: .standard)

  /// Urgent-mode configuration.
  public static let urgent = GuardrailConfiguration(mode: .urgent)

  /// Longest accepted candidate for ``mode``, at least one character.
  public var maximumCharacters: Int {
    max(1, mode == .urgent ? urgentMaximumCharacters : standardMaximumCharacters)
  }

  /// Retention threshold clamped to `0...1`.
  public var retentionThreshold: Double {
    min(max(minimumContentWordRetention, 0), 1)
  }
}
