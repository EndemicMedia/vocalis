/// Negation in both directions: lost, added, or moved off the word it negated.
extension GuardrailText {
  /// How `candidate` treats the negation of `input`.
  static func changesPolarity(_ candidate: String, from input: String) -> Bool {
    let portuguese = isPortuguese(input + " " + candidate)
    let said = polarity(of: input, portuguese: portuguese)
    let written = polarity(of: candidate, portuguese: portuguese)
    let isLost = said.isNegated && !written.isNegated
    let isAdded = !said.isNegated && written.isNegated
    // "no pain" as "No, I am in pain": the negator stays, its word is asserted.
    let isReleased = !said.targets.subtracting(written.negated)
      .isDisjoint(with: written.asserted)
    let isMoved = !written.targets.intersection(said.asserted)
      .subtracting(said.negated).isEmpty
    return isLost || isAdded || isReleased || isMoved
  }

  private struct Polarity {
    var isNegated = false
    /// The first content word after each negator.
    var targets: Set<String> = []
    /// Content words of clauses with a negator.
    var negated: Set<String> = []
    /// Content words of clauses without one.
    var asserted: Set<String> = []
  }

  /// A clause that is only "No", "Não" or "Never" still negates the answer.
  private static func polarity(of text: String, portuguese: Bool) -> Polarity {
    var result = Polarity()
    for clause in clauses(in: text) {
      let content = clause.filter { isContentToken($0, names: []) }
      guard let negator = clause.firstIndex(where: { isNegator($0, portuguese: portuguese) })
      else {
        result.asserted.formUnion(content)
        continue
      }
      result.isNegated = true
      result.negated.formUnion(content)
      if let target = clause[(negator + 1)...].first(where: { isContentToken($0, names: []) }) {
        result.targets.insert(target)
      }
    }
    return result
  }

  /// Bare "no" negates in English and is the preposition "in the" in pt-BR.
  static func isNegator(_ token: String, portuguese: Bool) -> Bool {
    GuardrailLexicon.negationMarkers.contains(token) || token.contains("n't")
      || (token == "no" && !portuguese)
  }

  /// An English word outweighs an accent or a marker: "no café" is English
  /// when the other side of the pair says "I want café".
  static func isPortuguese(_ text: String) -> Bool {
    let words = tokens(in: text)
    guard GuardrailLexicon.englishMarkers.isDisjoint(with: words) else { return false }
    return text.lowercased().contains(where: { "ãõçáéíóúâêô".contains($0) })
      || !GuardrailLexicon.portugueseMarkers.isDisjoint(with: words)
  }
}
