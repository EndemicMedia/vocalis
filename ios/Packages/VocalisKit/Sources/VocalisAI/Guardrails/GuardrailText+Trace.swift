/// The content-word trace: every word of a rewrite comes from the user's words
/// or from a closed add-list. Nothing here is an open paraphrase list.
extension GuardrailText {
  /// Words of `candidate` found neither in `input`, nor in `addable`, nor
  /// among numbers, which have their own rule.
  static func untracedWords(
    in candidate: String,
    from input: String,
    addable: Set<String>
  ) -> [String] {
    let portuguese = isPortuguese(input + " " + candidate)
    let heard = tokens(in: input)
    let isHeardNegated = heard.contains { isNegator($0, portuguese: portuguese) }
    return tokens(in: candidate).filter { token in
      !heard.contains(token) && !addable.contains(token) && !isNumberToken(token)
        && !(isHeardNegated && isNegator(token, portuguese: portuguese))
    }
  }

  /// `true` when `candidate` says what `input` said: every content word kept,
  /// none added beyond grammar, and the same polarity.
  static func isRestatement(_ candidate: String, of input: String) -> Bool {
    let written = Set(tokens(in: candidate))
    let kept = tokens(in: input).allSatisfy {
      written.contains($0) || !isContentToken($0, names: [])
    }
    return kept && !changesPolarity(candidate, from: input)
      && untracedWords(in: candidate, from: input, addable: GuardrailLexicon.grammarWords).isEmpty
  }

  /// `true` when a number other than one is said more or less often. "One" is
  /// left to the set comparison: "that one, the other one" counts nothing.
  static func changesCounts(_ candidate: String, from input: String) -> (
    lost: Bool, added: Bool
  ) {
    func counts(_ text: String) -> [Int: Int] {
      let values = tokens(in: text).compactMap { Int($0) ?? GuardrailLexicon.numberWords[$0] }
      return values.reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }
    let said = counts(input)
    let written = counts(candidate)
    func exceeds(_ first: [Int: Int], _ second: [Int: Int]) -> Bool {
      first.contains { value, count in
        count > second[value, default: 0] && (value != 1 || second[value] == nil)
      }
    }
    return (exceeds(said, written), exceeds(written, said))
  }
}
