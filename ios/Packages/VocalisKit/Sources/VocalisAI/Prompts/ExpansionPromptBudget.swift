import VocalisContracts

/// Hard limits the expansion prompt builder enforces (V4-T03).
///
/// The budget is counted in characters (grapheme clusters), because no
/// tokenizer crosses the frozen `LLMService` contract. ``estimatedTokens(for:)``
/// documents the conservative 4-characters-per-token estimate used for
/// diagnostics; the input budget itself is the hard limit.
///
/// Every limit is deterministic: the builder applies them in the documented
/// truncation order and never drops the fragment.
public struct ExpansionPromptBudget: Hashable, Sendable {
  /// Hard prompt budget in characters, including the system prompt and the
  /// fragment. The default leaves room for output tokens in a 2K-4K context.
  public static let defaultMaximumPromptCharacters = 4_000

  /// Most phrase-bank matches included.
  public static let defaultMaximumPhraseBankMatches = 4

  /// Longest phrase-bank snippet, in characters.
  public static let defaultMaximumPhraseBankMatchCharacters = 120

  /// Most custom vocabulary terms included.
  public static let defaultMaximumVocabularyTerms = 12

  /// Longest vocabulary term, in characters.
  public static let defaultMaximumVocabularyTermCharacters = 40

  /// Longest context-preset description, in characters.
  public static let defaultMaximumPresetCharacters = 200

  /// Longest style summary, in characters.
  public static let defaultMaximumStyleCharacters = 200

  /// Most previous turns included. History is off by default (04-on-device-ai
  /// section 4.3), so the default is zero.
  public static let defaultMaximumPreviousTurns = 0

  /// Longest previous turn, in characters.
  public static let defaultMaximumPreviousTurnCharacters = 120

  /// Hard prompt budget in characters, at most
  /// ``LLMInputLimits/maximumPromptLength``.
  public var maximumPromptCharacters: Int

  /// Most phrase-bank matches included.
  public var maximumPhraseBankMatches: Int

  /// Longest phrase-bank snippet, in characters.
  public var maximumPhraseBankMatchCharacters: Int

  /// Most custom vocabulary terms included.
  public var maximumVocabularyTerms: Int

  /// Longest vocabulary term, in characters.
  public var maximumVocabularyTermCharacters: Int

  /// Longest context-preset description, in characters.
  public var maximumPresetCharacters: Int

  /// Longest style summary, in characters.
  public var maximumStyleCharacters: Int

  /// Most previous turns included.
  public var maximumPreviousTurns: Int

  /// Longest previous turn, in characters.
  public var maximumPreviousTurnCharacters: Int

  /// The default budget.
  public static let `default` = ExpansionPromptBudget()

  /// Creates a budget; every parameter defaults to its documented value.
  public init(
    maximumPromptCharacters: Int = ExpansionPromptBudget.defaultMaximumPromptCharacters,
    maximumPhraseBankMatches: Int = ExpansionPromptBudget.defaultMaximumPhraseBankMatches,
    maximumPhraseBankMatchCharacters: Int =
      ExpansionPromptBudget.defaultMaximumPhraseBankMatchCharacters,
    maximumVocabularyTerms: Int = ExpansionPromptBudget.defaultMaximumVocabularyTerms,
    maximumVocabularyTermCharacters: Int =
      ExpansionPromptBudget.defaultMaximumVocabularyTermCharacters,
    maximumPresetCharacters: Int = ExpansionPromptBudget.defaultMaximumPresetCharacters,
    maximumStyleCharacters: Int = ExpansionPromptBudget.defaultMaximumStyleCharacters,
    maximumPreviousTurns: Int = ExpansionPromptBudget.defaultMaximumPreviousTurns,
    maximumPreviousTurnCharacters: Int =
      ExpansionPromptBudget.defaultMaximumPreviousTurnCharacters
  ) {
    self.maximumPromptCharacters = maximumPromptCharacters
    self.maximumPhraseBankMatches = maximumPhraseBankMatches
    self.maximumPhraseBankMatchCharacters = maximumPhraseBankMatchCharacters
    self.maximumVocabularyTerms = maximumVocabularyTerms
    self.maximumVocabularyTermCharacters = maximumVocabularyTermCharacters
    self.maximumPresetCharacters = maximumPresetCharacters
    self.maximumStyleCharacters = maximumStyleCharacters
    self.maximumPreviousTurns = maximumPreviousTurns
    self.maximumPreviousTurnCharacters = maximumPreviousTurnCharacters
  }

  /// Conservative token estimate for `characters`, using four characters per
  /// token rounded up. Diagnostic only: the hard limit is in characters.
  public static func estimatedTokens(for characters: Int) -> Int {
    guard characters > 0 else {
      return 0
    }
    return (characters + 3) / 4
  }

  /// Checks every limit.
  ///
  /// - Throws: ``ExpansionError/invalidConfiguration`` when the prompt budget
  ///   is outside `1...LLMInputLimits.maximumPromptLength`, a per-item
  ///   character limit is below 1, or a count limit is negative.
  public func validate() throws(ExpansionError) {
    guard (1...LLMInputLimits.maximumPromptLength).contains(maximumPromptCharacters) else {
      throw .invalidConfiguration
    }
    let characterLimits = [
      maximumPhraseBankMatchCharacters,
      maximumVocabularyTermCharacters,
      maximumPresetCharacters,
      maximumStyleCharacters,
      maximumPreviousTurnCharacters,
    ]
    guard characterLimits.allSatisfy({ $0 >= 1 }) else {
      throw .invalidConfiguration
    }
    let countLimits = [
      maximumPhraseBankMatches,
      maximumVocabularyTerms,
      maximumPreviousTurns,
    ]
    guard countLimits.allSatisfy({ $0 >= 0 }) else {
      throw .invalidConfiguration
    }
  }
}
