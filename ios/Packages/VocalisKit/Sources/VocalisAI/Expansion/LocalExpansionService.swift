import VocalisContracts

/// Concrete ``ExpansionService`` running the local expansion pipeline
/// (V4-T06).
///
/// One ``expand(_:)`` call runs:
///
/// 1. ``ExpansionRequest/validate()``: empty or over-long input fails before
///    any model work, so empty input is a no-op.
/// 2. ``ExpansionPromptBuilder``: the fragment and bounded context become one
///    prompt; the fragment stays verbatim and always last.
/// 3. ``LLMService/stream(prompt:config:)``: token text is concatenated into
///    the raw model output. The time budget travels in
///    ``LLMGenerationConfig/timeout`` and is enforced by the LLM adapter, which
///    ends the stream with ``LLMError/timedOut``.
/// 4. ``ExpansionCandidateParser``: strict structured decode first, salvage
///    second; a partial parse is kept and marked.
/// 5. ``RuleBasedGuardrailPolicy``: each candidate is checked against the
///    fragment. Candidates with a rejecting verdict are dropped, and so are
///    candidates below the configured content-word retention threshold
///    (``GuardrailReport/meetsRetentionThreshold``).
/// 6. ``CandidateRanker``: survivors are ranked for diversity and capped at
///    the request's candidate count, plus the Quick Wit candidate when asked.
///
/// Failure routing (``ExpansionError``):
/// - ``ExpansionError/modelUnavailable``: no model is loaded or the adapter
///   reports one missing. The UI offers the phrase-bank/manual fallback.
/// - ``ExpansionError/timedOut``: the generation budget expired. Retry and
///   the manual fallback stay available.
/// - ``ExpansionError/malformedOutput`` / ``ExpansionError/noCandidates``:
///   unusable output. The service retries up to
///   ``Configuration/maximumAttempts`` generations with the same prompt and
///   fragment before reporting the last error.
/// - ``ExpansionError/guardrailRejected``: every parsed candidate failed a
///   guardrail or the retention threshold.
/// - ``ExpansionError/cancelled``: ``cancel()`` or task cancellation ended the
///   call; no result is delivered afterwards.
///
/// View-model states map from this result/error seam: the caller shows the
/// in-flight state, maps a result to ready (or empty) with
/// ``ExpansionResult/isPartial``, and maps an error to its failed state.
/// `modelUnavailable`, `timedOut` and empty results all keep the manual
/// fallback available, because the fragment is never lost.
///
/// The service is an actor: concurrent calls supersede each other, only the
/// newest call can deliver a result, and no model, network or UI type crosses
/// it (NFR-043, NFR-044).
public actor LocalExpansionService: ExpansionService {
  /// Always ``ServiceOrigin/live``: this is the production orchestration, also
  /// when it is exercised with the deterministic fakes.
  public nonisolated var origin: ServiceOrigin {
    .live
  }

  /// Tuning of the orchestration.
  public struct Configuration: Hashable, Sendable {
    /// Default time budget of one generation attempt.
    ///
    /// Comfortably above the 2.5 s NFR-001 target so a cold device still gets
    /// its candidates, while a stuck runtime cannot hold the screen forever.
    public static let defaultTimeout = Duration.seconds(10)

    /// Attempts per call: 1 disables retry, 2 or more retries unusable output.
    public var maximumAttempts: Int

    /// Sampling settings and timeout passed to the LLM adapter.
    public var generationConfig: LLMGenerationConfig

    /// Prompt mode, which also selects the guardrail mode. A request with
    /// ``ExpansionRequest/isUrgent`` is urgent regardless.
    public var mode: ExpansionPromptMode

    /// Guardrail limits and the retention threshold.
    public var guardrailConfiguration: GuardrailConfiguration

    /// Creates a configuration.
    ///
    /// - Parameters:
    ///   - maximumAttempts: Attempts per call, clamped to at least 1.
    ///   - generationConfig: LLM settings; the default carries
    ///     ``defaultTimeout``.
    ///   - mode: Prompt and guardrail mode.
    ///   - guardrailConfiguration: Guardrail limits and retention threshold.
    public init(
      maximumAttempts: Int = 2,
      generationConfig: LLMGenerationConfig = LLMGenerationConfig(
        timeout: Configuration.defaultTimeout),
      mode: ExpansionPromptMode = .standard,
      guardrailConfiguration: GuardrailConfiguration = .default
    ) {
      self.maximumAttempts = max(1, maximumAttempts)
      self.generationConfig = generationConfig
      self.mode = mode
      self.guardrailConfiguration = guardrailConfiguration
    }

    /// The defaults: two attempts, a 10 s timeout, standard mode, 90%
    /// retention.
    public static let `default` = Configuration()
  }

  /// Local text generation. Protocol only.
  public let llm: any LLMService

  /// Prompt assembly. Pure and synchronous.
  public let promptBuilder: ExpansionPromptBuilder

  /// Structured output parser.
  public let parser: ExpansionCandidateParser

  /// Diversity ranker.
  public let ranker: CandidateRanker

  /// Orchestration tuning.
  public let configuration: Configuration

  /// One started pipeline, kept so a newer call can cancel and await it.
  private struct ActiveCall {
    /// Generation the pipeline belongs to.
    var generation: Int

    /// The running pipeline, resolved with its typed outcome.
    var task: Task<Result<ExpansionResult, ExpansionError>, Never>
  }

  /// Generation number of the newest call, or `nil` when none is in flight.
  private var activeGeneration: Int?

  /// Pipeline of the most recently started call, if it has not returned yet.
  ///
  /// A newer call cancels and awaits it before touching the LLM, so no stale
  /// `LLMService/stream(prompt:config:)` can run after the newest one.
  private var activeCall: ActiveCall?

  /// Last generation number handed out.
  private var nextGeneration = 0

  /// Creates the service.
  ///
  /// - Parameters:
  ///   - llm: Local text generation adapter.
  ///   - promptBuilder: Prompt assembly.
  ///   - parser: Structured output parser.
  ///   - ranker: Diversity ranker.
  ///   - configuration: Orchestration tuning.
  public init(
    llm: any LLMService,
    promptBuilder: ExpansionPromptBuilder = ExpansionPromptBuilder(),
    parser: ExpansionCandidateParser = ExpansionCandidateParser(),
    ranker: CandidateRanker = CandidateRanker(),
    configuration: Configuration = .default
  ) {
    self.llm = llm
    self.promptBuilder = promptBuilder
    self.parser = parser
    self.ranker = ranker
    self.configuration = configuration
  }

  /// Whether a call is in flight.
  public var isExpanding: Bool {
    activeGeneration != nil
  }

  public func expand(_ request: ExpansionRequest) async throws(ExpansionError)
    -> ExpansionResult
  {
    try request.validate()
    let prompt = try promptBuilder.buildPrompt(for: request, mode: configuration.mode)

    nextGeneration &+= 1
    let generation = nextGeneration
    activeGeneration = generation
    defer {
      if activeGeneration == generation {
        activeGeneration = nil
      }
      if activeCall?.generation == generation {
        activeCall = nil
      }
    }

    // Serialize with an older in-flight call. Cancelling it makes it stop at
    // its next generation check; awaiting it guarantees it can no longer call
    // `llm.stream` and supersede this call's stream. Another call may run
    // during the wait; the guard below makes sure only the newest continues.
    if let previous = activeCall, previous.generation != generation {
      previous.task.cancel()
      await llm.cancel()
      _ = await previous.task.value
    }
    guard isCurrent(generation), !Task.isCancelled else {
      throw .cancelled
    }

    let task = Task {
      await self.runPipeline(request: request, prompt: prompt, generation: generation)
    }
    activeCall = ActiveCall(generation: generation, task: task)
    let outcome = await withTaskCancellationHandler {
      await task.value
    } onCancel: {
      Task { await self.cancel(generation: generation) }
    }

    // A cancelled or superseded call never delivers a result, even when the
    // pipeline finished at the same moment.
    guard !Task.isCancelled, isCurrent(generation) else {
      throw .cancelled
    }
    switch outcome {
    case .success(let result):
      return result
    case .failure(let error):
      throw error
    }
  }

  /// Cancels the in-flight call and stops the LLM.
  ///
  /// Does not wait for the pipeline: the next ``expand(_:)`` awaits it before
  /// starting a stream. Calling it with nothing running is allowed.
  public func cancel() async {
    guard activeGeneration != nil else {
      return
    }
    activeGeneration = nil
    activeCall?.task.cancel()
    await llm.cancel()
  }

  /// Cancels `generation` when it is still the newest call.
  private func cancel(generation: Int) async {
    guard activeGeneration == generation else {
      return
    }
    await cancel()
  }

  /// Whether `generation` is still the newest call.
  private func isCurrent(_ generation: Int) -> Bool {
    activeGeneration == generation
  }
}

// MARK: - Pipeline

extension LocalExpansionService {
  /// Raw output of one finished generation.
  private struct GeneratedOutput {
    var text: String
    var modelMetadata: LLMModelMetadata?
  }

  /// Runs the generation attempts of one call.
  ///
  /// Parse failures (``ExpansionError/malformedOutput`` and
  /// ``ExpansionError/noCandidates``) are retried with the same prompt until
  /// ``Configuration/maximumAttempts`` is reached. LLM failures, cancellation,
  /// timeouts and guardrail rejections are not retried.
  private func runPipeline(
    request: ExpansionRequest,
    prompt: ExpansionPrompt,
    generation: Int
  ) async -> Result<ExpansionResult, ExpansionError> {
    var attempt = 1
    while true {
      if !isCurrent(generation) {
        return .failure(.cancelled)
      }
      if Task.isCancelled {
        await llm.cancel()
        return .failure(.cancelled)
      }
      switch await generate(prompt: prompt, generation: generation) {
      case .failure(let error):
        return .failure(error)
      case .success(let output):
        switch process(
          rawOutput: output.text,
          modelMetadata: output.modelMetadata,
          request: request
        ) {
        case .success(let result):
          return .success(result)
        case .failure(let error):
          guard shouldRetry(error), attempt < configuration.maximumAttempts else {
            return .failure(error)
          }
          attempt += 1
        }
      }
    }
  }

  /// Consumes one LLM stream into raw text.
  ///
  /// The loop checks the generation before every event, so a cancelled or
  /// superseded call stops at the next event and never keeps a token from a
  /// newer stream.
  private func generate(
    prompt: ExpansionPrompt,
    generation: Int
  ) async -> Result<GeneratedOutput, ExpansionError> {
    let loadedMetadata = await llm.modelMetadata
    // The call may have been superseded while metadata was resolving; never
    // start a stream for a lost generation, or it would supersede the newer
    // call's stream inside the adapter.
    guard isCurrent(generation) else {
      return .failure(.cancelled)
    }
    var rawOutput = ""
    let stream = await llm.stream(prompt: prompt.text, config: configuration.generationConfig)
    // Same window again: stream creation suspends, so re-check before
    // consuming. Dropping the stream is safe because adapters only cancel a
    // generation that is still their own.
    guard isCurrent(generation) else {
      return .failure(.cancelled)
    }
    for await event in stream {
      if !isCurrent(generation) {
        return .failure(.cancelled)
      }
      if Task.isCancelled {
        await llm.cancel()
        return .failure(.cancelled)
      }
      switch event {
      case .token(let token):
        rawOutput += token.text
      case .completed(let completion):
        return .success(
          GeneratedOutput(
            text: rawOutput,
            modelMetadata: completion.modelMetadata ?? loadedMetadata
          ))
      case .failed(let error):
        return .failure(Self.expansionError(for: error))
      }
    }
    if !isCurrent(generation) {
      return .failure(.cancelled)
    }
    if Task.isCancelled {
      // The stream ended because the consuming task was cancelled. Stop the
      // adapter too, so runtimes without their own termination hook stop
      // generating.
      await llm.cancel()
      return .failure(.cancelled)
    }
    // A stream that ends without a terminal event is a broken adapter.
    return .failure(.generationFailed)
  }

  /// Parses, guards and ranks one raw output.
  private func process(
    rawOutput: String,
    modelMetadata: LLMModelMetadata?,
    request: ExpansionRequest
  ) -> Result<ExpansionResult, ExpansionError> {
    let mode: ExpansionPromptMode = request.isUrgent ? .urgent : configuration.mode
    let wantsQuickWit = ExpansionPromptBuilder.asksForQuickWit(request, mode: mode)
    let parsed: ExpansionParseResult
    do {
      parsed = try parser.parse(
        rawOutput,
        maxCandidates: request.maxCandidates,
        extraCandidates: wantsQuickWit ? 1 : 0)
    } catch {
      return .failure(error)
    }

    var guardrailConfiguration = configuration.guardrailConfiguration
    guardrailConfiguration.mode = mode == .urgent ? .urgent : .standard
    let policy = RuleBasedGuardrailPolicy(configuration: guardrailConfiguration)

    let witIndex =
      wantsQuickWit && parsed.candidates.count > 1
      ? parsed.candidates.lastIndex { CandidateStyling.isPlayful($0.tone) }
      : nil
    let stripsEmoji = mode == .urgent || request.styleProfile?.content.emojiAllowed == false

    var survivors: [Candidate] = []
    var quickWit: Candidate?
    for (index, payload) in parsed.candidates.enumerated() {
      let text =
        stripsEmoji
        ? CandidateStyling.removingEmoji(from: payload.text, keepingThoseIn: request.fragment)
        : payload.text
      var candidate = Candidate(text: text, modelMetadata: modelMetadata)
      candidate.toneHint = CandidateStyling.toneHint(
        label: payload.tone, mode: mode, style: request.styleProfile)
      let report = policy.report(for: candidate, input: request.fragment)
      guard !report.verdict.isRejected else {
        continue
      }
      // A candidate can be free of violations and still drift from the
      // fragment's meaning; the retention threshold is the V4-T05 review item
      // this orchestration resolves.
      guard report.meetsRetentionThreshold else {
        continue
      }
      if index == witIndex {
        candidate.isQuickWit = true
        candidate.toneHint = .playful
        quickWit = candidate.checked(report.verdict)
      } else {
        survivors.append(candidate.checked(report.verdict))
      }
    }
    // A Quick Wit candidate alone never stands in for the core ones.
    guard !survivors.isEmpty else {
      return .failure(.guardrailRejected)
    }

    // The urgent limit is only a guardrail warning; prefer candidates within
    // it, but never leave an urgent request with nothing.
    if mode == .urgent {
      let short = survivors.filter { $0.text.count <= guardrailConfiguration.maximumCharacters }
      if !short.isEmpty {
        survivors = short
      }
    }

    // Quick Wit is extra: it never takes the slot of a core candidate (FR-044).
    var ranked = ranker.rank(survivors, maximum: request.maxCandidates)
    guard !ranked.isEmpty else {
      return .failure(.noCandidates)
    }
    if let quickWit {
      let tokens = ExpansionTextNormalizer.tokens(in: quickWit.text)
      let isDuplicate = ranked.contains {
        ExpansionTextNormalizer.similarity(
          between: tokens, and: ExpansionTextNormalizer.tokens(in: $0.text))
          >= ranker.similarityThreshold
      }
      if !isDuplicate {
        ranked.append(quickWit.ranked(ranked.count + 1, score: nil))
      }
    }
    return .success(
      ExpansionResult(
        candidates: ranked,
        modelMetadata: modelMetadata,
        isPartial: parsed.isPartial
      ))
  }

  /// Whether `error` is worth another generation.
  private func shouldRetry(_ error: ExpansionError) -> Bool {
    switch error {
    case .malformedOutput, .noCandidates:
      true
    default:
      false
    }
  }

  /// Maps an LLM failure to the expansion failure the UI routes on.
  ///
  /// Missing or unloadable models become ``ExpansionError/modelUnavailable`` so
  /// the phrase-bank/manual fallback is offered; cancellation and timeout keep
  /// their identity.
  private static func expansionError(for error: LLMError) -> ExpansionError {
    switch error {
    case .modelNotLoaded, .modelUnavailable, .modelLoadFailed:
      .modelUnavailable
    case .cancelled:
      .cancelled
    case .timedOut:
      .timedOut
    case .emptyPrompt, .promptTooLong, .invalidConfiguration:
      .invalidConfiguration
    case .generationFailed:
      .generationFailed
    }
  }
}
