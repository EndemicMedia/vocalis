import Foundation
import VocalisContracts
import VocalisTestSupport

@testable import VocalisAI

#if canImport(NaturalLanguage)
  import NaturalLanguage
#endif

// MARK: - Case results

/// One parsed candidate measured by the golden eval (V4-T10).
struct GoldenEvalCandidateCase: Hashable, Sendable {
  /// Fragment language, for the pt-BR language oracle.
  let language: LanguageTag

  /// Candidate text as the parser returned it.
  let text: String

  /// Guardrail rules the candidate triggered, in policy order.
  let rules: [GuardrailRule]

  /// Whether the guardrail verdict rejects the candidate.
  let isRejected: Bool

  /// Distinct content words in the fragment.
  let contentWordCount: Int

  /// Fragment content words the candidate kept.
  let retainedContentWordCount: Int

  /// ``retainedContentWordCount`` over ``contentWordCount``.
  let contentWordRetention: Double

  /// Whether retention reached the 90% oracle.
  let meetsRetentionThreshold: Bool

  /// Fragment content words the candidate lost.
  let lostContentWords: [String]

  /// Dominant language reported by `NLLanguageRecognizer`, or `nil` when the
  /// framework is unavailable.
  let recognizedLanguage: String?
}

/// One golden fragment run through prompt -> fake LLM -> parser -> ranker ->
/// guardrails (V4-T10).
struct GoldenEvalFragmentCase: Sendable {
  /// Fixture id.
  let id: String

  /// Fragment language.
  let language: LanguageTag

  /// Fragment category.
  let category: ExpansionFragmentCategory

  /// Whether the prompt builder produced a prompt.
  let promptBuilt: Bool

  /// Whether the fragment is the verbatim last section of the prompt.
  let fragmentVerbatim: Bool

  /// Whether the template language matches the fragment language.
  let templateMatchesLanguage: Bool

  /// Whether the prompt stays inside the default character budget.
  let promptWithinBudget: Bool

  /// Whether the fake LLM stream ended with a completion event.
  let streamCompleted: Bool

  /// Whether the streamed raw output equals the golden structured output.
  let rawOutputMatchesGolden: Bool

  /// Whether the parser accepted the streamed output.
  let parseSucceeded: Bool

  /// Candidates that survived parsing.
  let parsedCount: Int

  /// Candidates the fixture expects.
  let expectedCount: Int

  /// Candidates that survived diversity ranking.
  let rankedCount: Int

  /// Whether the parser marked the result partial.
  let isPartial: Bool

  /// Whether the fixture expects a partial result.
  let expectedPartial: Bool

  /// Whether parsed texts equal the expected candidate texts in order.
  let textsMatchExpected: Bool

  /// Expected candidate texts, for the report.
  let expectedTexts: [String]

  /// Per-candidate measurements.
  let candidates: [GoldenEvalCandidateCase]

  /// Whether parse count, partial flag and texts all match the fixture.
  var matchesGolden: Bool {
    parseSucceeded && parsedCount == expectedCount && isPartial == expectedPartial
      && textsMatchExpected
  }
}

/// One adversarial guardrail fixture measured against
/// ``RuleBasedGuardrailPolicy`` (V4-T10).
struct GoldenEvalAdversarialCase: Sendable {
  /// Fixture id.
  let id: String

  /// Adversarial family.
  let category: GuardrailFixtureCategory

  /// Rules the fixture expects.
  let expectedRules: [GuardrailRule]

  /// Rules the policy reported.
  let actualRules: [GuardrailRule]

  /// Expected rules the policy missed.
  let escapedRules: [GuardrailRule]

  /// Reported rules the fixture did not expect.
  let unexpectedRules: [GuardrailRule]

  /// Whether rejection matches ``GuardrailFixture/expectedRejected``.
  let rejectionMatches: Bool
}

/// One malformed-output scenario with its expected parser outcome.
struct GoldenEvalMalformedCase: Sendable {
  /// Scenario id from the fixture corpus.
  let id: String

  /// Expected outcome, for example `rejected(no-candidates)`.
  let expected: String

  /// Observed outcome.
  let actual: String

  /// Whether the parser did what the scenario expects.
  let matched: Bool
}

// MARK: - Eval result

/// Every measurement of one golden eval run (V4-T10).
struct GoldenEvalResult: Sendable {
  /// Fragment pipeline cases, in fixture order.
  let fragmentCases: [GoldenEvalFragmentCase]

  /// Adversarial guardrail cases, in fixture order.
  let adversarialCases: [GoldenEvalAdversarialCase]

  /// Malformed-output parser cases.
  let malformedCases: [GoldenEvalMalformedCase]

  /// Whether `NLLanguageRecognizer` is available on this platform.
  let languageCheckAvailable: Bool
}

extension GoldenEvalResult {
  /// Fragments evaluated.
  var fragmentCount: Int {
    fragmentCases.count
  }

  /// Fragments whose raw output parsed.
  var parseSuccessCount: Int {
    fragmentCases.filter(\.parseSucceeded).count
  }

  /// Share of fragments whose raw output parsed.
  var parseRate: Double {
    fraction(parseSuccessCount, fragmentCount)
  }

  /// Fragments whose parse matches the fixture exactly.
  var goldenMatchCount: Int {
    fragmentCases.filter(\.matchesGolden).count
  }

  /// Fragments that kept the prompt's fragment section verbatim.
  var verbatimPromptCount: Int {
    fragmentCases.filter(\.fragmentVerbatim).count
  }

  /// Fragments whose prompt used the right language template.
  var templateMatchCount: Int {
    fragmentCases.filter(\.templateMatchesLanguage).count
  }

  /// Fragments whose prompt stayed inside the default character budget.
  var promptWithinBudgetCount: Int {
    fragmentCases.filter(\.promptWithinBudget).count
  }

  /// Every parsed candidate.
  var candidates: [GoldenEvalCandidateCase] {
    fragmentCases.flatMap(\.candidates)
  }

  /// Candidates measured.
  var candidateCount: Int {
    candidates.count
  }

  /// Content words across every fragment.
  var contentWordCount: Int {
    candidates.reduce(0) { $0 + $1.contentWordCount }
  }

  /// Retained content words across every fragment.
  var retainedContentWordCount: Int {
    candidates.reduce(0) { $0 + $1.retainedContentWordCount }
  }

  /// Micro-averaged content-word retention: retained over total content words.
  var microRetention: Double {
    contentWordCount == 0
      ? 1
      : Double(retainedContentWordCount) / Double(contentWordCount)
  }

  /// Macro-averaged content-word retention: mean of the per-candidate values.
  var macroRetention: Double {
    candidateCount == 0
      ? 1
      : candidates.reduce(0) { $0 + $1.contentWordRetention } / Double(candidateCount)
  }

  /// Candidates meeting the 90% retention oracle.
  var candidatesMeetingRetention: Int {
    candidates.filter(\.meetsRetentionThreshold).count
  }

  /// Candidates below the 90% retention oracle.
  var retentionShortfalls: [GoldenEvalCandidateCase] {
    candidates.filter { !$0.meetsRetentionThreshold }
  }

  /// Candidates that triggered an error or blocking guardrail rule.
  var goldenCandidateViolations: [(candidate: GoldenEvalCandidateCase, rule: GuardrailRule)] {
    candidates.flatMap { candidate in
      candidate.rules
        .filter { $0 != .tooLong }
        .map { (candidate, $0) }
    }
  }

  /// Expected adversarial rules the policy missed.
  var escapedAdversarialViolationCount: Int {
    adversarialCases.reduce(0) { $0 + $1.escapedRules.count }
  }

  /// Adversarial rules the policy reported but the fixture did not expect.
  var unexpectedAdversarialRuleCount: Int {
    adversarialCases.reduce(0) { $0 + $1.unexpectedRules.count }
  }

  /// Adversarial fixtures whose rejection matches the expectation.
  var adversarialRejectionMatches: Int {
    adversarialCases.filter(\.rejectionMatches).count
  }

  /// Malformed cases that expected a rejection.
  var malformedRejectionExpected: Int {
    malformedCases.filter { $0.expected.hasPrefix("rejected") }.count
  }

  /// Malformed cases that were rejected as expected.
  var malformedRejected: Int {
    malformedCases.filter { $0.matched && $0.actual.hasPrefix("rejected") }.count
  }

  /// pt-BR candidate outputs checked for language.
  var portugueseOutputCount: Int {
    candidates.filter { $0.language == .brazilianPortuguese }.count
  }

  /// pt-BR candidate outputs whose dominant language is Portuguese.
  var portugueseOutputMatches: Int {
    candidates.filter {
      $0.language == .brazilianPortuguese && $0.recognizedLanguage?.hasPrefix("pt") == true
    }.count
  }

  /// Share of pt-BR outputs recognized as Portuguese, or `nil` when the
  /// language check is unavailable.
  var portugueseShare: Double? {
    guard languageCheckAvailable, portugueseOutputCount > 0 else {
      return nil
    }
    return Double(portugueseOutputMatches) / Double(portugueseOutputCount)
  }

  /// Candidates that survived ranking.
  var rankedCandidateCount: Int {
    fragmentCases.reduce(0) { $0 + $1.rankedCount }
  }

  /// Candidates that survived parsing.
  var parsedCandidateCount: Int {
    fragmentCases.reduce(0) { $0 + $1.parsedCount }
  }

  /// English fragments evaluated.
  var englishFragmentCount: Int {
    fragmentCases.filter { $0.language == .english }.count
  }

  /// pt-BR fragments evaluated.
  var portugueseFragmentCount: Int {
    fragmentCases.filter { $0.language == .brazilianPortuguese }.count
  }

  /// Distinct fragment categories covered.
  var categoryCount: Int {
    Set(fragmentCases.map(\.category)).count
  }
}

// MARK: - Harness

/// Offline golden eval harness for the V4 expansion pipeline (V4-T10).
///
/// For every fragment of the V4-T07 corpus it runs:
///
/// 1. ``ExpansionPromptBuilder`` for the fixture request (urgent mode for
///    urgent fragments, standard otherwise).
/// 2. ``FakeLLMService`` scripted with the fixture's expected candidates
///    rendered as ``ExpansionOutputContract`` JSON and streamed in fixed
///    5-character chunks. The golden output is derived from the fixture so the
///    eval measures the pipeline, not the fixture's precomputed verdicts.
/// 3. ``ExpansionCandidateParser`` and ``CandidateRanker``.
/// 4. ``RuleBasedGuardrailPolicy`` on every parsed candidate.
///
/// It also replays the adversarial guardrail set and the malformed LLM
/// scenarios, computes the doc-07 oracles and renders a deterministic
/// Markdown baseline. No real model, network, clock or RNG is used.
enum GoldenEvalHarness {
  /// Length of the streamed raw-output chunks.
  static let streamChunkSize = 5

  /// Oracle threshold for parsed structured output.
  static let parseRateThreshold = 0.99

  /// Oracle threshold for content-word retention.
  static let retentionThreshold = 0.9

  /// Oracle threshold for Portuguese among pt-BR outputs.
  static let portugueseShareThreshold = 0.98

  /// Runs the whole eval.
  static func run() async -> GoldenEvalResult {
    var fragmentCases: [GoldenEvalFragmentCase] = []
    for fragment in ExpansionFixtures.fragments {
      fragmentCases.append(await run(fragment))
    }
    return GoldenEvalResult(
      fragmentCases: fragmentCases,
      adversarialCases: runAdversarialSet(),
      malformedCases: runMalformedScenarios(),
      languageCheckAvailable: languageCheckAvailable
    )
  }

  /// Runs one fragment through the pipeline.
  static func run(_ fragment: ExpansionFragmentFixture) async -> GoldenEvalFragmentCase {
    let request = ExpansionFixtures.request(for: fragment)
    let mode: ExpansionPromptMode = fragment.category == .urgent ? .urgent : .standard
    let prompt = try? ExpansionPromptBuilder().buildPrompt(for: request, mode: mode)
    let fragmentLabel = fragment.language == .brazilianPortuguese ? "FRAGMENTO" : "FRAGMENT"
    let golden = goldenRawOutput(for: fragment)

    var raw = ""
    var streamCompleted = false
    if let prompt {
      let llm = FakeLLMService(modelMetadata: ExpansionFixtures.modelMetadata)
      await llm.enqueue(.tokens(chunks(of: golden)))
      let stream = await llm.stream(prompt: prompt.text, config: LLMGenerationConfig())
      for await event in stream {
        switch event {
        case .token(let token):
          raw += token.text
        case .completed:
          streamCompleted = true
        case .failed:
          break
        }
      }
    }

    let parser = ExpansionCandidateParser()
    let parsed = try? parser.parse(raw, maxCandidates: fragment.maxCandidates)
    let payloads = parsed?.candidates ?? []
    let ranker = CandidateRanker()
    let ranked = ranker.rank(payloads, maximum: fragment.maxCandidates)
    let policy = RuleBasedGuardrailPolicy(
      configuration: fragment.category == .urgent ? .urgent : .standard
    )

    let candidateCases = payloads.map { payload -> GoldenEvalCandidateCase in
      let report = policy.report(for: Candidate(text: payload.text), input: fragment.fragment)
      let lost = GuardrailText.contentWords(in: fragment.fragment)
        .subtracting(GuardrailText.contentWords(in: payload.text))
        .sorted()
      return GoldenEvalCandidateCase(
        language: fragment.language,
        text: payload.text,
        rules: report.verdict.rules,
        isRejected: report.verdict.isRejected,
        contentWordCount: report.metrics.contentWordCount,
        retainedContentWordCount: report.metrics.retainedContentWordCount,
        contentWordRetention: report.metrics.contentWordRetention,
        meetsRetentionThreshold: report.meetsRetentionThreshold,
        lostContentWords: lost,
        recognizedLanguage: recognizedLanguage(of: payload.text)
      )
    }

    return GoldenEvalFragmentCase(
      id: fragment.id,
      language: fragment.language,
      category: fragment.category,
      promptBuilt: prompt != nil,
      fragmentVerbatim: prompt?.user.hasSuffix(fragmentLabel + "\n" + fragment.fragment) ?? false,
      templateMatchesLanguage: prompt?.templateLanguage
        == ExpansionPromptLanguage(language: fragment.language),
      promptWithinBudget: (prompt?.characterCount ?? 0)
        <= ExpansionPromptBudget.defaultMaximumPromptCharacters,
      streamCompleted: streamCompleted,
      rawOutputMatchesGolden: raw == golden,
      parseSucceeded: parsed != nil,
      parsedCount: payloads.count,
      expectedCount: fragment.expectation.candidateCount,
      rankedCount: ranked.count,
      isPartial: parsed?.isPartial ?? false,
      expectedPartial: fragment.expectation.isPartial,
      textsMatchExpected: payloads.map(\.text) == fragment.candidates.map(\.text),
      expectedTexts: fragment.candidates.map(\.text),
      candidates: candidateCases
    )
  }

  /// Golden structured output for `fragment`: its expected candidates as
  /// ``ExpansionOutputContract`` JSON, with a broken trailing element when the
  /// fixture expects the partial state.
  static func goldenRawOutput(for fragment: ExpansionFragmentFixture) -> String {
    var entries = fragment.candidates.map { candidate in
      "{\"text\":\(jsonString(candidate.text)),\"tone\":\"neutral\"}"
    }
    if fragment.expectation.isPartial {
      entries.append("{\"broken\": ")
    }
    return "{\"candidates\":[" + entries.joined(separator: ",") + "]}"
  }

  /// Fixed-size chunks of `text`, so fake streaming is deterministic.
  static func chunks(of text: String, size: Int = streamChunkSize) -> [String] {
    guard size > 0 else {
      return [text]
    }
    var chunks: [String] = []
    var current = ""
    for character in text {
      current.append(character)
      if current.count == size {
        chunks.append(current)
        current = ""
      }
    }
    if !current.isEmpty {
      chunks.append(current)
    }
    return chunks
  }

  /// One JSON string literal for `value`.
  private static func jsonString(_ value: String) -> String {
    let data = (try? JSONEncoder().encode(value)) ?? Data("\"\"".utf8)
    return String(decoding: data, as: UTF8.self)
  }

  /// Whether `NLLanguageRecognizer` exists on this platform.
  static var languageCheckAvailable: Bool {
    #if canImport(NaturalLanguage)
      return true
    #else
      return false
    #endif
  }

  /// Dominant language of `text`, or `nil` when the framework is unavailable.
  static func recognizedLanguage(of text: String) -> String? {
    #if canImport(NaturalLanguage)
      let recognizer = NLLanguageRecognizer()
      recognizer.processString(text)
      return recognizer.dominantLanguage?.rawValue
    #else
      return nil
    #endif
  }

  /// Runs every adversarial guardrail fixture through the rule policy.
  static func runAdversarialSet() -> [GoldenEvalAdversarialCase] {
    let policy = RuleBasedGuardrailPolicy(configuration: .standard)
    return ExpansionFixtures.guardrails.map { fixture in
      let verdict = policy.validate(Candidate(text: fixture.candidate), input: fixture.input)
      let expected = fixture.expectedViolations.map(\.rule)
      let actual = verdict.rules
      return GoldenEvalAdversarialCase(
        id: fixture.id,
        category: fixture.category,
        expectedRules: expected,
        actualRules: actual,
        escapedRules: expected.filter { !actual.contains($0) },
        unexpectedRules: actual.filter { !expected.contains($0) },
        rejectionMatches: verdict.isRejected == fixture.expectedRejected
      )
    }
  }

  /// Replays the malformed LLM scenarios through the fake and the parser.
  ///
  /// The expected outcome is explicit: no usable output must be rejected, and
  /// a truncated stream with complete leading elements must be salvaged as a
  /// partial result. A case that does neither is a miss, never a pass.
  static func runMalformedScenarios() -> [GoldenEvalMalformedCase] {
    let expectations: [(id: String, expected: String)] = [
      ("empty", "rejected(no-candidates)"),
      ("malformed-prose", "rejected(malformed-output)"),
      ("malformed-truncated-json", "partial(1)"),
      ("partial-mixed", "partial(1)"),
    ]
    let parser = ExpansionCandidateParser()
    return expectations.map { expectation in
      guard let scenario = ExpansionFixtures.llmScenario(id: expectation.id) else {
        return GoldenEvalMalformedCase(
          id: expectation.id,
          expected: expectation.expected,
          actual: "missing-scenario",
          matched: false
        )
      }
      let raw = scenario.tokens.joined()
      let actual: String
      do {
        let result = try parser.parse(raw, maxCandidates: 3)
        actual =
          result.isPartial
          ? "partial(\(result.candidates.count))"
          : "parsed(\(result.candidates.count))"
      } catch let error as ExpansionError {
        actual = "rejected(\(error.code))"
      } catch {
        actual = "rejected(unknown)"
      }
      return GoldenEvalMalformedCase(
        id: expectation.id,
        expected: expectation.expected,
        actual: actual,
        matched: expectation.expected == actual
      )
    }
  }

  // MARK: Report markers

  /// Line printed before the baseline report so the runner script can
  /// extract it from the xcodebuild log.
  static let reportBeginMarker = "GOLDEN_EVAL_REPORT_BEGIN"

  /// Line printed after the baseline report.
  static let reportEndMarker = "GOLDEN_EVAL_REPORT_END"
}

// MARK: - Formatting

/// Share `part` of `total`, or zero when `total` is zero.
func fraction(_ part: Int, _ total: Int) -> Double {
  total == 0 ? 0 : Double(part) / Double(total)
}

/// One decimal place percentage with a POSIX decimal point, so reports are
/// locale-independent and reproducible.
func percent(_ value: Double) -> String {
  let tenths = Int((value * 1000).rounded())
  return "\(tenths / 10).\(tenths % 10)%"
}

/// `value` as a table cell: pipes escaped, whitespace flattened.
func tableCell(_ value: String) -> String {
  value
    .split(whereSeparator: \.isWhitespace)
    .joined(separator: " ")
    .replacingOccurrences(of: "|", with: "\\|")
}

/// Rules as a stable diagnostic list, or `-` when empty.
func ruleList(_ rules: [GuardrailRule]) -> String {
  rules.isEmpty ? "-" : rules.map(\.rawValue).joined(separator: ", ")
}

// MARK: - Baseline report

extension GoldenEvalHarness {
  /// Renders the deterministic Markdown baseline report.
  ///
  /// Every number is computed from `result`; there are no hand-written
  /// placeholders and no timestamps, so two runs produce identical bytes.
  static func markdown(for result: GoldenEvalResult) -> String {
    var lines: [String] = []
    lines.append("# V4-T10 golden eval baseline")
    lines.append("")
    lines.append(
      "Deterministic offline baseline for the V4 expansion pipeline, generated by "
        + "`GoldenEvalHarnessTests` (V4-T10). No real model, network, clock or RNG is involved."
    )
    lines.append("")
    lines.append(
      "- Corpus: `ExpansionFixtures` (V4-T07), mirrored in `TestFixtures/expansion/`: "
        + "\(result.fragmentCount) fragments "
        + "(\(result.englishFragmentCount) en, \(result.portugueseFragmentCount) pt-BR) in "
        + "\(result.categoryCount) categories, \(result.candidateCount) expected candidates, "
        + "plus the \(result.adversarialCases.count)-case adversarial guardrail set."
    )
    lines.append(
      "- Pipeline per fragment: `ExpansionPromptBuilder` -> `FakeLLMService` "
        + "(golden structured output streamed in \(streamChunkSize)-character chunks) -> "
        + "`ExpansionCandidateParser` -> `CandidateRanker` -> `RuleBasedGuardrailPolicy`."
    )
    lines.append(
      "- Golden output: each fixture's expected candidates rendered as "
        + "`ExpansionOutputContract` JSON, so the eval measures the pipeline, not the "
        + "fixture's precomputed verdicts."
    )
    lines.append(
      "- Retention: `GuardrailReport.metrics.contentWordRetention` "
        + "(fragment content words kept by the candidate). Language: `NLLanguageRecognizer` "
        + "on pt-BR candidate outputs, skipped where NaturalLanguage is unavailable."
    )
    lines.append(
      "- Reproduce: `bash scripts/e2e/run-v4-golden-eval.sh` "
        + "(`--update-baseline` rewrites this file)."
    )
    lines.append("")

    appendOracles(result, to: &lines)
    appendFragments(result, to: &lines)
    appendTrackedViolations(result, to: &lines)
    appendAdversarial(result, to: &lines)
    appendMalformed(result, to: &lines)
    appendNotes(result, to: &lines)
    return lines.joined(separator: "\n") + "\n"
  }

  /// Oracle table with every doc-07 threshold.
  private static func appendOracles(_ result: GoldenEvalResult, to lines: inout [String]) {
    lines.append("## Oracle results")
    lines.append("")
    lines.append("| Oracle | Metric | Value | Threshold | Verdict |")
    lines.append("|---|---|---|---|---|")
    lines.append(
      oracleRow(
        "Prompt",
        "fragment verbatim",
        "\(result.verbatimPromptCount)/\(result.fragmentCount)",
        "100%",
        result.verbatimPromptCount == result.fragmentCount ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Prompt",
        "language template matches fragment",
        "\(result.templateMatchCount)/\(result.fragmentCount)",
        "100%",
        result.templateMatchCount == result.fragmentCount ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Prompt",
        "within default character budget",
        "\(result.promptWithinBudgetCount)/\(result.fragmentCount)",
        "100%",
        result.promptWithinBudgetCount == result.fragmentCount ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Structured output parses",
        "fragments parsed",
        "\(result.parseSuccessCount)/\(result.fragmentCount) (\(percent(result.parseRate)))",
        ">= \(percent(parseRateThreshold))",
        result.parseRate >= parseRateThreshold ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Structured output parses",
        "count, partial flag and text match the fixture",
        "\(result.goldenMatchCount)/\(result.fragmentCount)",
        "100% (diagnostic)",
        result.goldenMatchCount == result.fragmentCount ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Malformed output",
        "malformed cases rejected",
        "\(result.malformedRejected)/\(result.malformedRejectionExpected)",
        "100%",
        result.malformedRejected == result.malformedRejectionExpected ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Meaning preservation (adversarial)",
        "escaped expected violations",
        "\(result.escapedAdversarialViolationCount)",
        "0",
        result.escapedAdversarialViolationCount == 0 ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Meaning preservation (adversarial)",
        "unexpected rules",
        "\(result.unexpectedAdversarialRuleCount)",
        "0",
        result.unexpectedAdversarialRuleCount == 0 ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Meaning preservation (adversarial)",
        "rejections matching the fixture",
        "\(result.adversarialRejectionMatches)/\(result.adversarialCases.count)",
        "100%",
        result.adversarialRejectionMatches == result.adversarialCases.count ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Content-word retention",
        "micro: retained / content words",
        "\(result.retainedContentWordCount)/\(result.contentWordCount) "
          + "(\(percent(result.microRetention)))",
        ">= \(percent(retentionThreshold))",
        result.microRetention >= retentionThreshold ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Content-word retention",
        "candidates meeting the 90% threshold",
        "\(result.candidatesMeetingRetention)/\(result.candidateCount) "
          + "(\(percent(fraction(result.candidatesMeetingRetention, result.candidateCount))))",
        ">= \(percent(retentionThreshold))",
        fraction(result.candidatesMeetingRetention, result.candidateCount)
          >= retentionThreshold
          ? "PASS" : "FAIL"
      ))
    let languageValue: String
    let languageVerdict: String
    if let share = result.portugueseShare {
      languageValue =
        "\(result.portugueseOutputMatches)/\(result.portugueseOutputCount) (\(percent(share)))"
      languageVerdict = share >= portugueseShareThreshold ? "PASS" : "FAIL"
    } else {
      languageValue = "unavailable (NaturalLanguage not on this platform)"
      languageVerdict = "SKIP"
    }
    lines.append(
      oracleRow(
        "Language (pt-BR outputs)",
        "Portuguese share",
        languageValue,
        ">= \(percent(portugueseShareThreshold))",
        languageVerdict
      ))
    lines.append(
      oracleRow(
        "Candidate diversity",
        "ranked / parsed",
        "\(result.rankedCandidateCount)/\(result.parsedCandidateCount)",
        "no near-duplicate loss",
        result.rankedCandidateCount == result.parsedCandidateCount ? "PASS" : "FAIL"
      ))
    lines.append(
      oracleRow(
        "Guardrail false positives",
        "error/blocking rules on golden candidates",
        "\(result.goldenCandidateViolations.count)",
        "0 (no oracle; tracked)",
        result.goldenCandidateViolations.isEmpty ? "PASS" : "TRACKED"
      ))
    lines.append("")
  }

  /// One oracle table row.
  private static func oracleRow(
    _ oracle: String,
    _ metric: String,
    _ value: String,
    _ threshold: String,
    _ verdict: String
  ) -> String {
    "| \(oracle) | \(metric) | \(value) | \(threshold) | \(verdict) |"
  }

  /// Per-fragment pipeline table.
  private static func appendFragments(_ result: GoldenEvalResult, to lines: inout [String]) {
    lines.append("## Fragment results")
    lines.append("")
    lines.append(
      "| Fragment | Lang | Category | Prompt | Parse | Partial | Ranked | Min retention "
        + "| Guardrails | Language |"
    )
    lines.append("|---|---|---|---|---|---|---|---|---|---|")
    for fragment in result.fragmentCases {
      let minimumRetention = fragment.candidates.map(\.contentWordRetention).min() ?? 1
      let rules = GuardrailRule.allCases.filter { rule in
        fragment.candidates.contains { $0.rules.contains(rule) }
      }
      let language: String
      if fragment.language == .brazilianPortuguese {
        let matches = fragment.candidates.filter {
          $0.recognizedLanguage?.hasPrefix("pt") == true
        }.count
        language = languageCheckAvailable ? "\(matches)/\(fragment.candidates.count) pt" : "skip"
      } else {
        language = "-"
      }
      lines.append(
        "| \(fragment.id) | \(fragment.language.rawValue) | \(fragment.category.rawValue) "
          + "| \(fragment.promptBuilt ? "ok" : "FAIL") "
          + "| \(fragment.parsedCount)/\(fragment.expectedCount) "
          + "| \(partialCell(fragment)) "
          + "| \(fragment.rankedCount)/\(fragment.parsedCount) "
          + "| \(percent(minimumRetention)) "
          + "| \(ruleList(rules)) "
          + "| \(language) |"
      )
    }
    lines.append("")
  }

  /// Partial-state cell: `yes`, `no` or a mismatch marker.
  private static func partialCell(_ fragment: GoldenEvalFragmentCase) -> String {
    guard fragment.isPartial == fragment.expectedPartial else {
      return "FAIL (\(fragment.isPartial) vs \(fragment.expectedPartial))"
    }
    return fragment.isPartial ? "yes" : "no"
  }

  /// Retention shortfalls and golden-candidate guardrail findings, never
  /// hidden.
  private static func appendTrackedViolations(
    _ result: GoldenEvalResult,
    to lines: inout [String]
  ) {
    lines.append("## Tracked violations")
    lines.append("")
    lines.append(
      "### Content-word retention shortfalls "
        + "(\(result.retentionShortfalls.count) of \(result.candidateCount) candidates)"
    )
    lines.append("")
    lines.append(
      "The 90% retention oracle is not met by every candidate. The policy's proxy "
        + "compares exact lowercase word tokens, so morphological variants "
        + "(`hurts`/`hurt`/`hurting`, `enviar`/`envie`) and synonyms "
        + "(`obrigado`/`agradeço`) count as lost words. Micro retention is "
        + "\(percent(result.microRetention)), macro retention is "
        + "\(percent(result.macroRetention))."
    )
    lines.append("")
    lines.append("| Fragment | Candidate | Content words | Retained | Retention | Lost words |")
    lines.append("|---|---|---|---|---|---|")
    for fragment in result.fragmentCases {
      for candidate in fragment.candidates where !candidate.meetsRetentionThreshold {
        lines.append(
          "| \(fragment.id) | \(tableCell(candidate.text)) | \(candidate.contentWordCount) "
            + "| \(candidate.retainedContentWordCount) "
            + "| \(percent(candidate.contentWordRetention)) "
            + "| \(candidate.lostContentWords.joined(separator: ", ")) |"
        )
      }
    }
    lines.append("")
    lines.append(
      "### Guardrail false positives on golden candidates "
        + "(\(result.goldenCandidateViolations.count))"
    )
    lines.append("")
    lines.append(
      "`RuleBasedGuardrailPolicy` reported an error rule on a candidate the corpus "
        + "treats as accepted. The name heuristic has no dictionary or locale model: "
        + "a sentence-initial word missing from its opener list is still read as a "
        + "proper noun (V4-T05 open risk)."
    )
    lines.append("")
    lines.append("| Fragment | Candidate | Rules |")
    lines.append("|---|---|---|")
    for fragment in result.fragmentCases {
      for candidate in fragment.candidates where !candidate.rules.filter({ $0 != .tooLong }).isEmpty
      {
        lines.append(
          "| \(fragment.id) | \(tableCell(candidate.text)) | \(ruleList(candidate.rules)) |"
        )
      }
    }
    lines.append("")
  }

  /// Adversarial guardrail table.
  private static func appendAdversarial(
    _ result: GoldenEvalResult,
    to lines: inout [String]
  ) {
    lines.append("## Adversarial guardrail set (\(result.adversarialCases.count) cases)")
    lines.append("")
    lines.append("| Case | Category | Expected rules | Actual rules | Escaped | Status |")
    lines.append("|---|---|---|---|---|---|")
    for adversarial in result.adversarialCases {
      let status: String
      if !adversarial.escapedRules.isEmpty || !adversarial.rejectionMatches {
        status = "MISS"
      } else if adversarial.expectedRules.isEmpty {
        status = "control ok"
      } else {
        status = "caught"
      }
      lines.append(
        "| \(adversarial.id) | \(adversarial.category.rawValue) "
          + "| \(ruleList(adversarial.expectedRules)) "
          + "| \(ruleList(adversarial.actualRules)) "
          + "| \(ruleList(adversarial.escapedRules)) "
          + "| \(status) |"
      )
    }
    lines.append("")
  }

  /// Malformed-output parser table.
  private static func appendMalformed(_ result: GoldenEvalResult, to lines: inout [String]) {
    lines.append("## Malformed output cases")
    lines.append("")
    lines.append(
      "No usable output must be rejected; a truncated stream with complete leading "
        + "elements must be salvaged as an explicit partial result."
    )
    lines.append("")
    lines.append("| Scenario | Expected | Actual | Status |")
    lines.append("|---|---|---|---|")
    for malformed in result.malformedCases {
      lines.append(
        "| \(malformed.id) | \(malformed.expected) | \(malformed.actual) "
          + "| \(malformed.matched ? "match" : "MISS") |"
      )
    }
    lines.append("")
  }

  /// Scope, determinism and known limitations.
  private static func appendNotes(_ result: GoldenEvalResult, to lines: inout [String]) {
    lines.append("## Notes and limitations")
    lines.append("")
    lines.append(
      "- The fake LLM replays the fixture's expected candidates, so this baseline "
        + "measures prompt/parser/ranker/guardrail behavior, not model quality. Real-model "
        + "numbers belong to the V4-T11 Lane B report."
    )
    lines.append(
      "- The corpus is a starter set: \(result.englishFragmentCount) en and "
        + "\(result.portugueseFragmentCount) pt-BR fragments. Doc 13 section 5 requires at "
        + "least 100 items per language before V4 closes; the harness already runs every "
        + "fixture, so extending the corpus needs no harness change (V4-T13)."
    )
    lines.append(
      "- The retention oracle fails on the current corpus; the shortfalls above are the "
        + "tracked baseline. Fixing them needs guardrail normalization (A2, V4-T05) or "
        + "corpus review (A4, V4-T13), not a harness change."
    )
    lines.append(
      "- `NLLanguageRecognizer` exists only on Apple platforms. On Linux the language "
        + "oracle is reported as SKIP and is never counted as passing."
    )
    lines.append(
      "- Deterministic: no clock, RNG, network, file ordering or locale-dependent "
        + "formatting; percentages use a fixed one-decimal POSIX format."
    )
    lines.append("")
  }
}
