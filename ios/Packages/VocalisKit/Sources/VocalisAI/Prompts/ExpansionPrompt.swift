import VocalisContracts

/// Language variant of the expansion prompt template (V4-T03).
///
/// The MVP ships English and Brazilian Portuguese (ADR-010). Any other
/// language uses the English template and names the requested language in the
/// rules, so the model still answers in the fragment's language.
public enum ExpansionPromptLanguage: String, Hashable, Sendable, CaseIterable {
  /// English template.
  case english = "en"

  /// Brazilian Portuguese template.
  case brazilianPortuguese = "pt-BR"

  /// Picks the template for `language`: Portuguese for a `pt` primary
  /// subtag, English otherwise.
  public init(language: LanguageTag) {
    let primarySubtag = language.rawValue.split(separator: "-").first?.lowercased()
    self = primarySubtag == "pt" ? .brazilianPortuguese : .english
  }
}

/// Conversational mode the prompt is assembled for (V4-T03).
///
/// The frozen V4 request carries a style instead of a mode field, so the
/// builder takes the mode explicitly and defaults to ``standard``. V5 adds the
/// richer style model.
public enum ExpansionPromptMode: String, Hashable, Sendable, CaseIterable {
  /// Natural, complete sentence.
  case standard

  /// One short, direct sentence with no decoration.
  case urgent
}

/// Context category the prompt builder shortened or dropped (V4-T03).
///
/// Content-free by construction, so it is safe for diagnostics. Categories
/// are reported in declaration order.
public enum ExpansionPromptTruncation: String, Hashable, Sendable, CaseIterable {
  /// Style summary was shortened.
  case styleSummary

  /// Context preset was shortened or dropped.
  case contextPreset

  /// Phrase-bank matches were shortened, capped or dropped.
  case phraseBank

  /// Custom vocabulary was shortened, capped or dropped.
  case customVocabulary

  /// Previous turns were shortened, capped or dropped.
  case previousTurns
}

/// One assembled expansion prompt (V4-T03).
///
/// ``system`` holds the fixed role, rules and structured output contract;
/// ``user`` holds the bounded context followed by the fragment, which is
/// always the last content and always verbatim. ``text`` is what is passed to
/// `LLMService.stream(prompt:config:)`.
///
/// The value is deterministic: the same request and budget always produce the
/// same prompt, with no dates, identifiers or locale-dependent formatting.
public struct ExpansionPrompt: Hashable, Sendable {
  /// Fixed role, rules and output contract.
  public var system: String

  /// Bounded context sections followed by the verbatim fragment.
  public var user: String

  /// Language of the fragment.
  public var language: LanguageTag

  /// Template variant that was used.
  public var templateLanguage: ExpansionPromptLanguage

  /// Conversational mode the prompt was assembled for.
  public var mode: ExpansionPromptMode

  /// Candidate count the contract asks for.
  public var maxCandidates: Int

  /// Context categories that were shortened or dropped, in declaration order.
  public var truncations: [ExpansionPromptTruncation]

  /// Full prompt: the system part, a blank line, then the user part.
  public var text: String {
    system + "\n\n" + user
  }

  /// Length of ``text`` in characters (grapheme clusters).
  public var characterCount: Int {
    text.count
  }

  /// Conservative token estimate of ``text``; see
  /// ``ExpansionPromptBudget/estimatedTokens(for:)``.
  public var estimatedTokenCount: Int {
    ExpansionPromptBudget.estimatedTokens(for: characterCount)
  }

  init(
    system: String,
    user: String,
    language: LanguageTag,
    templateLanguage: ExpansionPromptLanguage,
    mode: ExpansionPromptMode,
    maxCandidates: Int,
    truncations: [ExpansionPromptTruncation]
  ) {
    self.system = system
    self.user = user
    self.language = language
    self.templateLanguage = templateLanguage
    self.mode = mode
    self.maxCandidates = maxCandidates
    self.truncations = truncations
  }
}
