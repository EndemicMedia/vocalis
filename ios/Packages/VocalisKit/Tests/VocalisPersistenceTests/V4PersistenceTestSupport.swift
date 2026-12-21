import Foundation
import VocalisContracts
import VocalisTestSupport

/// Model provenance shared by the V4 persistence tests.
func makeLLMModelMetadata() -> LLMModelMetadata {
  LLMModelMetadata(
    id: "qwen3-1.7b-4bit",
    displayName: "Qwen3 1.7B",
    version: "1.0",
    quantization: "4-bit",
    runtimeIdentifier: "mlx-swift",
    contextWindowTokens: 32_768
  )
}

/// Model-authored candidate with rank, score and an optional verdict.
func makeCandidate(
  text: String = "Expanded candidate text",
  modelMetadata: LLMModelMetadata? = makeLLMModelMetadata(),
  isEdited: Bool = false,
  isUserAuthored: Bool = false,
  rank: Int? = 2,
  score: Double? = 0.75,
  guardrailStatus: GuardrailVerdict? = GuardrailVerdict(
    violations: [
      GuardrailViolation(rule: .factAdded, severity: .warning)
    ]
  )
) -> Candidate {
  Candidate(
    text: text,
    modelMetadata: modelMetadata,
    isEdited: isEdited,
    isUserAuthored: isUserAuthored,
    rank: rank,
    score: score,
    guardrailStatus: guardrailStatus
  )
}

/// Selection carrying every field the save wiring persists.
func makeSelection(
  candidate: Candidate = makeCandidate(),
  inputText: String = "short fragment",
  language: LanguageTag = .english,
  inputSource: UtteranceSource = .text,
  styleName: String? = "Concise",
  spokenAt: Date = LocalDataFixtures.referenceDate.addingTimeInterval(90)
) -> CandidateSelection {
  CandidateSelection(
    candidate: candidate,
    inputText: inputText,
    language: language,
    inputSource: inputSource,
    styleName: styleName,
    spokenAt: spokenAt
  )
}
