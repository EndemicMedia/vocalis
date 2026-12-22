/// Fragment-to-candidates orchestration (FR-031, FR-039, FR-097; frozen in
/// V4-T01).
///
/// The service owns the whole expansion pipeline behind one seam: prompt
/// building, local LLM generation, parsing, guardrails and ranking. UI and view
/// models depend only on this protocol and the value types in this file, never
/// on MLX, Core ML, a parser or a concrete view model (NFR-043, NFR-044). The
/// implementation lives in `VocalisAI`; `VocalisTestSupport` provides a
/// deterministic fake.
///
/// Rules every conformer follows:
/// - **Validate first.** ``ExpansionRequest/validate()`` runs before any model
///   work. Empty input is a no-op: it throws
///   ``ExpansionError/emptyInput`` and generates nothing.
/// - **Bounded output.** At most ``ExpansionRequest/maxCandidates`` candidates
///   are returned, each validated by ``Candidate/validate()``, ranked by
///   ``Candidate/rank`` and never carrying a blocking guardrail violation.
///   With ``ExpansionRequest/isQuickWitEnabled``, one more candidate marked
///   ``Candidate/isQuickWit`` may follow them; it never takes the place of one
///   of them (FR-044).
/// - **Partial results are explicit.** When the model output is partly
///   malformed, valid candidates are returned with
///   ``ExpansionResult/isPartial`` `true`; nothing garbage is returned.
/// - **Typed, content-free errors.** Failures are ``ExpansionError`` values
///   that never carry fragment or candidate text (NFR-023).
/// - **Cancellation.** ``cancel()`` (or cancelling the calling task) ends the
///   in-flight call with ``ExpansionError/cancelled``. No stale result is
///   delivered afterwards (NFR-013).
/// - **Metadata for history.** ``ExpansionResult/modelMetadata`` is the local
///   model that produced the candidates, or `nil` when none did; save wiring
///   records it with the selected candidate.
public protocol ExpansionService: AppService {
  /// Expands `request` into ranked candidates.
  ///
  /// - Throws: ``ExpansionError`` for invalid input, cancellation, timeout,
  ///   an unavailable model, malformed output, no candidates or a guardrail
  ///   rejection.
  func expand(_ request: ExpansionRequest) async throws(ExpansionError) -> ExpansionResult

  /// Cancels the in-flight ``expand(_:)`` call, if any. Does not unload the
  /// LLM. Calling it with nothing running is allowed.
  func cancel() async
}

/// One expansion request: the fragment plus the bounded context the prompt
/// builder may use.
public struct ExpansionRequest: Hashable, Sendable {
  /// Most candidates one request may ask for.
  public static let maximumCandidates = 3

  /// Fewest candidates one request may ask for.
  public static let minimumCandidates = 1

  /// Text to expand, exactly as typed or transcribed.
  public var fragment: String

  /// Language of ``fragment``; the prompt and candidates use it.
  public var language: LanguageTag

  /// Active style summary, or `nil` for the default style.
  public var style: ExpansionStyle?

  /// Optional bounded context (phrase matches, vocabulary, preset, prior
  /// turns).
  public var context: ExpansionContext?

  /// How many candidates to ask for, from ``minimumCandidates`` to
  /// ``maximumCandidates``.
  public var maxCandidates: Int

  /// Full style read from ``ProfileRepository`` for this generation (V5), or
  /// `nil`. When set, it replaces ``style``.
  public var styleProfile: StyleProfile?

  /// Urgent mode: short, direct output without decoration. Never used for
  /// diagnosis or emergency instructions.
  public var isUrgent: Bool

  /// Ask for one extra playful candidate that keeps the core intent (FR-044).
  public var isQuickWitEnabled: Bool

  /// Creates a request.
  public init(
    fragment: String,
    language: LanguageTag,
    style: ExpansionStyle? = nil,
    context: ExpansionContext? = nil,
    maxCandidates: Int = ExpansionRequest.maximumCandidates,
    styleProfile: StyleProfile? = nil,
    isUrgent: Bool = false,
    isQuickWitEnabled: Bool = false
  ) {
    self.fragment = fragment
    self.language = language
    self.style = style
    self.context = context
    self.maxCandidates = maxCandidates
    self.styleProfile = styleProfile
    self.isUrgent = isUrgent
    self.isQuickWitEnabled = isQuickWitEnabled
  }

  /// Checks the fragment and candidate count without trimming the fragment.
  ///
  /// - Throws: ``ExpansionError/emptyInput`` when the fragment is empty or only
  ///   whitespace; ``ExpansionError/inputTooLong(limit:)`` above
  ///   ``ContentLimits/maximumTextLength``;
  ///   ``ExpansionError/invalidConfiguration`` when ``maxCandidates`` is
  ///   outside its range.
  public func validate() throws(ExpansionError) {
    guard !fragment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw .emptyInput
    }
    guard fragment.count <= ContentLimits.maximumTextLength else {
      throw .inputTooLong(limit: ContentLimits.maximumTextLength)
    }
    guard (Self.minimumCandidates...Self.maximumCandidates).contains(maxCandidates) else {
      throw .invalidConfiguration
    }
  }
}

/// Style summary handed to the prompt builder.
///
/// Rich style editing belongs to V5 (`StyleProfile`); V4 only passes a name and
/// a bounded natural-language summary, so no V5 shape is frozen here.
public struct ExpansionStyle: Hashable, Sendable, Codable {
  /// Style name, for example `concise` or `warm`.
  public var name: String

  /// Bounded style instructions for the prompt, for example tone, length,
  /// formality and emoji preference.
  public var summary: String

  /// Creates a style summary.
  public init(name: String, summary: String) {
    self.name = name
    self.summary = summary
  }
}

/// Bounded context the prompt builder may include.
///
/// The prompt builder enforces its own token budget and truncation order; this
/// type only carries the values.
public struct ExpansionContext: Hashable, Sendable, Codable {
  /// Context preset name, for example `clinic`.
  public var presetName: String?

  /// Bounded preset description, or `nil`.
  public var presetContext: String?

  /// Top phrase-bank matches, already ordered by the caller.
  public var phraseBankMatches: [String]

  /// Custom vocabulary terms.
  public var customVocabulary: [String]

  /// Optional previous turns for continuity, oldest first.
  public var previousTurns: [String]

  /// Creates a context.
  public init(
    presetName: String? = nil,
    presetContext: String? = nil,
    phraseBankMatches: [String] = [],
    customVocabulary: [String] = [],
    previousTurns: [String] = []
  ) {
    self.presetName = presetName
    self.presetContext = presetContext
    self.phraseBankMatches = phraseBankMatches
    self.customVocabulary = customVocabulary
    self.previousTurns = previousTurns
  }
}

/// What one expansion produced.
public struct ExpansionResult: Hashable, Sendable {
  /// Ranked candidates, at most the request's maximum, plus the Quick Wit
  /// candidate when one was asked for.
  public var candidates: [Candidate]

  /// Local model that produced them, or `nil`.
  public var modelMetadata: LLMModelMetadata?

  /// `true` when some model output was malformed and dropped while valid
  /// candidates were kept.
  public var isPartial: Bool

  /// Creates a result.
  public init(
    candidates: [Candidate],
    modelMetadata: LLMModelMetadata? = nil,
    isPartial: Bool = false
  ) {
    self.candidates = candidates
    self.modelMetadata = modelMetadata
    self.isPartial = isPartial
  }

  /// `true` when no candidate survived.
  public var isEmpty: Bool {
    candidates.isEmpty
  }
}

/// Every failure an ``ExpansionService`` reports (FR-097, NFR-013).
///
/// Cases carry limits only, never fragment or candidate text (NFR-023).
public enum ExpansionError: Error, Hashable, Sendable, Codable {
  /// The fragment is empty or only whitespace. Nothing was generated.
  case emptyInput

  /// The fragment is longer than `limit` characters. Nothing was generated.
  case inputTooLong(limit: Int)

  /// A request setting, such as the candidate count, is outside its range.
  case invalidConfiguration

  /// The call was cancelled by ``ExpansionService/cancel()`` or task
  /// cancellation.
  case cancelled

  /// The call exceeded its time budget.
  case timedOut

  /// No local LLM is loaded or installed.
  case modelUnavailable

  /// The LLM or parser failed.
  case generationFailed

  /// The model output did not match the structured contract and no valid
  /// candidate could be salvaged.
  case malformedOutput

  /// The model produced no usable candidate.
  case noCandidates

  /// Every candidate was rejected by guardrails.
  case guardrailRejected

  /// Stable content-free diagnostics code for logs and test assertions.
  public var code: String {
    switch self {
    case .emptyInput:
      "empty-input"
    case .inputTooLong:
      "input-too-long"
    case .invalidConfiguration:
      "invalid-configuration"
    case .cancelled:
      "cancelled"
    case .timedOut:
      "timed-out"
    case .modelUnavailable:
      "model-unavailable"
    case .generationFailed:
      "generation-failed"
    case .malformedOutput:
      "malformed-output"
    case .noCandidates:
      "no-candidates"
    case .guardrailRejected:
      "guardrail-rejected"
    }
  }
}
