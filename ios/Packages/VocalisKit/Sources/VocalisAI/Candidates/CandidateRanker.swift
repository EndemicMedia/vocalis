import VocalisContracts

/// Deterministic diversity ranker for expansion candidates (V4-T04).
///
/// Two candidates are near-duplicates when the Jaccard similarity of their
/// lowercase word-token sets is at or above ``similarityThreshold``. Token
/// sets ignore case, punctuation and whitespace, so "I need water." and
/// "i need water!" are the same phrasing, while "I need water." and
/// "Could I have water?" are not.
///
/// Ranking:
/// 1. Every candidate gets a diversity score: one minus its average
///    similarity to all other candidates. Higher is more distinct.
/// 2. Candidates are visited by score, highest first, ties in model order.
/// 3. A candidate is accepted when it is below the threshold against every
///    accepted candidate, then capped at `maximum`.
/// 4. Accepted candidates get a 1-based ``Candidate/rank`` in acceptance
///    order and their diversity score as ``Candidate/score``.
///
/// The ranker is pure and deterministic: no RNG, no clock, no model. It does
/// not rewrite candidate text and keeps candidate identity.
public struct CandidateRanker: Sendable {
  /// Similarity at or above which two candidates count as near-duplicates.
  public var similarityThreshold: Double

  /// Creates a ranker. `similarityThreshold` is clamped to `0...1`.
  public init(similarityThreshold: Double = 0.8) {
    self.similarityThreshold = min(max(similarityThreshold, 0), 1)
  }

  /// Ranks and caps `candidates`.
  ///
  /// Blank candidates are ignored. Near-duplicates are dropped rather than
  /// merged, so a result can be shorter than `maximum`. The input values are
  /// not mutated.
  public func rank(
    _ candidates: [Candidate],
    maximum: Int = ExpansionRequest.maximumCandidates
  ) -> [Candidate] {
    guard maximum > 0 else {
      return []
    }
    let usable = candidates.filter {
      !ExpansionTextNormalizer.singleLine($0.text).isEmpty
    }
    guard !usable.isEmpty else {
      return []
    }
    if usable.count == 1 {
      return [usable[0].ranked(1, score: 1)]
    }

    let tokenSets = usable.map { ExpansionTextNormalizer.tokens(in: $0.text) }
    let scores = tokenSets.indices.map { index in
      var total = 0.0
      for other in tokenSets.indices where other != index {
        total += ExpansionTextNormalizer.similarity(
          between: tokenSets[index],
          and: tokenSets[other]
        )
      }
      return 1 - total / Double(tokenSets.count - 1)
    }
    let order = usable.indices.sorted { left, right in
      if scores[left] != scores[right] {
        return scores[left] > scores[right]
      }
      return left < right
    }

    var ranked: [Candidate] = []
    var acceptedTokens: [Set<String>] = []
    for index in order {
      let tokens = tokenSets[index]
      let maximumSimilarity =
        acceptedTokens.map {
          ExpansionTextNormalizer.similarity(between: tokens, and: $0)
        }.max() ?? 0
      guard acceptedTokens.isEmpty || maximumSimilarity < similarityThreshold
      else {
        continue
      }
      ranked.append(usable[index].ranked(ranked.count + 1, score: scores[index]))
      acceptedTokens.append(tokens)
      if ranked.count == maximum {
        break
      }
    }
    return ranked
  }

  /// Ranks parsed payloads, discarding their tone labels.
  ///
  /// Convenience bridge from ``ExpansionCandidateParser`` output to the
  /// ``Candidate`` values the expansion pipeline and UI use.
  public func rank(
    _ candidates: [ExpansionCandidatePayload],
    maximum: Int = ExpansionRequest.maximumCandidates
  ) -> [Candidate] {
    rank(candidates.map { Candidate(text: $0.text) }, maximum: maximum)
  }
}
