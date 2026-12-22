/// Phrases whose head word looks like a new referent but names nothing.
///
/// Every exemption is a closed phrase tied to what the fragment says, and
/// none may leave new content unchecked behind it. Synonyms and paraphrases
/// ("assistance" for "help") are deliberately not listed: a word list cannot
/// tell when they keep the meaning, so they stay reported.
extension GuardrailText {
  /// `true` when `clause[index]` belongs to a phrase that adds no referent to
  /// `input`, given as lowercase words.
  static func isNonReferential(at index: Int, in clause: [String], input: [String]) -> Bool {
    let token = clause[index]
    let previous = index > 0 ? clause[index - 1] : ""
    let head = clause[..<index]
    let tail = clause[(index + 1)...]
    let endsClause = tail.isEmpty
    // `true` when `tail` holds nothing the fragment does not already say.
    func addsNothing(_ words: ArraySlice<String>) -> Bool {
      words.allSatisfy {
        input.contains($0) || GuardrailLexicon.commonWords.contains($0)
          || GuardrailLexicon.negationMarkers.contains($0)
      }
    }

    switch token {
    case "bit":
      // "in a bit" restates "later"; "move it a bit" softens a movement. A
      // bare "it hurts a bit" would play down a symptom, so it is not listed.
      guard previous == "a", endsClause else {
        return false
      }
      if head.dropLast().last == "in" {
        return input.contains("later")
      }
      // "move the pillow", "please move me": not "move hurts a bit".
      let request = head.first == "please" ? head.dropFirst() : head
      guard request.first == "move", let object = request.dropFirst().first else {
        return false
      }
      return (object == "me" || GuardrailLexicon.determiners.contains(object))
        && input.contains("move")

    case "moment", "momento":
      // "Give me a moment" restates a request to wait.
      return ["a", "um"].contains(previous) && endsClause
        && input.contains { ["wait", "espera", "espere"].contains($0) }

    case "o'clock", "horas":
      // The clock time must already be in the fragment: "at 6", "às 6".
      // "at 8" may also be a level on a scale, so those are not read as times.
      let preposition = token == "horas" ? "às" : "at"
      let hours = token == "horas" ? 0...23 : 1...12
      guard endsClause, head.dropLast().last == preposition,
        numbers(inTokens: [previous]).allSatisfy(hours.contains),
        !input.contains(where: ["pain", "level", "dor", "nível"].contains)
      else {
        return false
      }
      let value = numbers(inTokens: [previous])
      return zip(input, input.dropFirst()).contains {
        $0 == preposition && !numbers(inTokens: [$1]).isDisjoint(with: value)
      }

    case "cup", "cups", "xícara", "xícaras":
      // "2 teas" said as "2 cups of tea". Drinks only: a "cup" of medicine
      // is a dose.
      let drinks = [
        "tea": ["tea", "teas"], "coffee": ["coffee", "coffees"],
        "chá": ["chá", "chás"], "café": ["café", "cafés"],
      ]
      guard tail.count >= 2, ["of", "de"].contains(tail[tail.startIndex]),
        let forms = drinks[tail[tail.startIndex + 1]]
      else {
        return false
      }
      return zip(input, input.dropFirst()).contains {
        $0 == previous && forms.contains($1)
      }

    case "part":
      // "play the part of a doctor" for "pretend you are a doctor".
      guard head.suffix(2) == ["play", "the"], input.contains("pretend"), tail.first == "of"
      else {
        return false
      }
      let role = tail.dropFirst().drop { ["a", "an"].contains($0) }
      return role.count == 1 && role.allSatisfy(input.contains)

    case "papel":
      // "fazer o papel de médico" for "finja que você é médico". "Papel" is
      // also "paper", so both the verb and the role are required.
      guard head.suffix(2) == ["fazer", "o"], input.contains("finja") || input.contains("finge"),
        tail.first == "de"
      else {
        return false
      }
      let role = tail.dropFirst().drop { ["um", "uma"].contains($0) }
      return role.count == 1 && role.allSatisfy(input.contains)

    case "achar", "procurar", "encontrar":
      // "ajudar a achar": here "a" is a preposition, not an article.
      return previous == "a" && ["ajuda", "ajudar", "ajude"].contains(head.dropLast().last ?? "")

    case "gente":
      // "a gente se vê" is the pronoun "we" in a farewell.
      guard previous == "a", tail.first == "se", ["vê", "fala"].contains(tail.dropFirst().first),
        input.first == "até" || input.first == "falamos" || input.contains("tchau")
      else {
        return false
      }
      return addsNothing(tail.dropFirst(2))

    case "coisa":
      // Cleft "camarão é uma coisa que não como" about a subject the fragment
      // already names.
      let subject = head.dropLast(2)
      return head.suffix(2) == ["é", "uma"] && subject.last.map(input.contains) == true
        && tail.first == "que" && addsNothing(tail)

    case "possible":
      return clause == ["is", "that", "possible"]

    case "go":
      // "Does bus 42 go to Oxford Street?" asks about a numbered line.
      guard head.first == "does", head.count >= 3, tail.first == "to" else {
        return false
      }
      let line = Array(head.suffix(2))
      return isNumberToken(line[1])
        && zip(input, input.dropFirst()).contains { $0 == line[0] && $1 == line[1] }
        && addsNothing(tail.dropFirst())

    default:
      return false
    }
  }
}
