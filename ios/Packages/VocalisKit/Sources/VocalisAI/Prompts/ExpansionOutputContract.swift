import VocalisContracts

/// Structured output contract of fragment expansion (V4-T03).
///
/// The prompt asks the local model for exactly one JSON object:
///
/// ```text
/// {"candidates":[{"text":"...","tone":"..."}],"caveat":"..."}
/// ```
///
/// - `candidates` is required and holds one to
///   ``ExpansionRequest/maximumCandidates`` entries, plus one when Quick Wit
///   is asked for (FR-044). Each entry has a non-empty `text` and a short
///   `tone` label.
/// - `caveat` is optional and only present when the fragment is ambiguous.
///
/// The parser (V4-T04) validates raw model output against this contract with
/// ``ExpansionOutputPayload``; the prompt builder only documents and renders
/// it. No model output is parsed here.
public enum ExpansionOutputContract {
  /// JSON key of the candidate array.
  public static let candidatesKey = "candidates"

  /// JSON key of a candidate's utterance.
  public static let textKey = "text"

  /// JSON key of a candidate's tone label.
  public static let toneKey = "tone"

  /// JSON key of the optional ambiguity caveat.
  public static let caveatKey = "caveat"

  /// Longest accepted tone label, in characters.
  public static let maximumToneCharacters = 40

  /// Longest accepted caveat, in characters.
  public static let maximumCaveatCharacters = 160

  /// Deterministic example object asking for `maxCandidates` entries.
  ///
  /// The example is valid JSON under this contract and is safe to embed in a
  /// prompt: it contains placeholders, never user content.
  public static func exampleJSON(maxCandidates: Int) -> String {
    let count = min(
      max(maxCandidates, ExpansionRequest.minimumCandidates),
      ExpansionRequest.maximumCandidates + 1
    )
    let entries = (1...count).map { index in
      "{\"\(textKey)\":\"candidate \(index)\",\"\(toneKey)\":\"tone \(index)\"}"
    }
    return "{\"\(candidatesKey)\":[\(entries.joined(separator: ","))]}"
  }
}

/// One candidate of the model's structured output (V4-T03).
///
/// Wire shape only: the parser (V4-T04) owns validation and salvage.
public struct ExpansionCandidatePayload: Codable, Hashable, Sendable {
  /// Expanded utterance.
  public var text: String

  /// Short tone label, for example `friendly`.
  public var tone: String

  /// Creates a payload candidate.
  public init(text: String, tone: String) {
    self.text = text
    self.tone = tone
  }
}

/// Top-level model output under ``ExpansionOutputContract`` (V4-T03).
///
/// Wire shape only: the parser (V4-T04) owns validation and salvage.
public struct ExpansionOutputPayload: Codable, Hashable, Sendable {
  /// Candidate entries, in the model's order.
  public var candidates: [ExpansionCandidatePayload]

  /// Optional ambiguity note.
  public var caveat: String?

  /// Creates a payload.
  public init(candidates: [ExpansionCandidatePayload], caveat: String? = nil) {
    self.candidates = candidates
    self.caveat = caveat
  }
}
