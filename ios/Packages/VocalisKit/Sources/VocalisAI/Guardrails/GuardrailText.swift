import Foundation

/// Deterministic text analysis for the rule-based guardrail policy (V4-T05).
///
/// All helpers are pure, locale-independent and synchronous: no model, no
/// network, no clock. They only read text; nothing here logs or stores it.
enum GuardrailText {
  /// `text` flattened to one trimmed, space-separated line.
  ///
  /// Control and format characters (including newlines and bidirectional
  /// overrides) become spaces.
  static func singleLine(_ text: String) -> String {
    var parts: [String] = []
    for scalar in text.unicodeScalars {
      switch scalar.properties.generalCategory {
      case .control, .format, .lineSeparator, .paragraphSeparator:
        parts.append(" ")
      default:
        parts.append(String(scalar))
      }
    }
    return parts.joined()
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
  }

  /// Words of `text` with their original case.
  ///
  /// A word is a maximal run of letters and digits; an apostrophe stays
  /// inside a word when it is followed by a letter, so "don't" is one word.
  static func rawTokens(in text: String) -> [String] {
    var tokens: [String] = []
    var current = ""
    let characters = Array(text)
    var index = 0
    while index < characters.count {
      let character = characters[index]
      if character.isLetter || character.isNumber {
        current.append(character)
      } else if character == "'" || character == "’" {
        let next = index + 1 < characters.count ? characters[index + 1] : nil
        if !current.isEmpty, let next, next.isLetter {
          current.append("'")
        } else if !current.isEmpty {
          tokens.append(current)
          current.removeAll(keepingCapacity: true)
        }
      } else if !current.isEmpty {
        tokens.append(current)
        current.removeAll(keepingCapacity: true)
      }
      index += 1
    }
    if !current.isEmpty {
      tokens.append(current)
    }
    return tokens
  }

  /// Lowercase words of `text`.
  static func tokens(in text: String) -> [String] {
    rawTokens(in: text).map { $0.lowercased() }
  }

  /// `true` when `token` names a number as a digit or a number word.
  static func isNumberToken(_ token: String) -> Bool {
    Int(token) != nil || GuardrailLexicon.numberWords[token] != nil
  }

  /// Numeric values named in `text`, from digits and en/pt number words.
  ///
  /// Canonical values let "2 tickets" and "two tickets" compare equal.
  static func numbers(in text: String) -> Set<Int> {
    numbers(inTokens: tokens(in: text))
  }

  /// Numeric values named in `tokens`.
  static func numbers(inTokens tokens: [String]) -> Set<Int> {
    var values: Set<Int> = []
    for token in tokens {
      if let value = Int(token) {
        values.insert(value)
      } else if let value = GuardrailLexicon.numberWords[token] {
        values.insert(value)
      }
    }
    return values
  }

  /// Capitalized words that look like proper nouns, lowercased.
  ///
  /// A word is a name candidate when it is capitalized, has more than one
  /// character and is not a common function word. This is a heuristic: the
  /// policy has no dictionary or locale model, so unusual sentence-initial
  /// common words can be mistaken for names.
  static func nameCandidates(in text: String) -> Set<String> {
    capitalizedCandidates(in: text, includeSentenceInitial: true)
  }

  /// Names a candidate must keep, lowercased.
  ///
  /// Like ``nameCandidates(in:)``, except that a listed common opener
  /// (``GuardrailLexicon/sentenceOpeners``) is not a name when it starts a
  /// sentence. Any other sentence-initial capital is still required, so
  /// dropping "Ana needs water"'s subject is reported.
  static func requiredNames(in text: String) -> Set<String> {
    var names: Set<String> = []
    var followsAbbreviation = false
    for sentence in text.split(whereSeparator: { ".!?\n".contains($0) }) {
      var words = rawTokens(in: String(sentence))[...]
      // "Dr. Close" and "J. Book" are names, not a new sentence.
      let continuesName = followsAbbreviation
      followsAbbreviation =
        words.last.map { word in
          word.count == 1 || GuardrailLexicon.titleAbbreviations.contains(word.lowercased())
        } ?? false
      if !continuesName, let first = words.first,
        GuardrailLexicon.sentenceOpeners.contains(first.lowercased())
      {
        words = words.dropFirst()
      }
      // Scan the rest joined, so a repeated mid-sentence use stays a name.
      names.formUnion(nameCandidates(in: words.joined(separator: " ")))
    }
    return names
  }

  /// Capitalized non-function words for retention scoring.
  ///
  /// Sentence-initial capitals are excluded: "Water is important" starts with
  /// a common noun, and counting it as a name would hide its loss.
  static func contentNameCandidates(in text: String) -> Set<String> {
    capitalizedCandidates(in: text, includeSentenceInitial: false)
  }

  /// Capitalized words that look like proper nouns, lowercased.
  private static func capitalizedCandidates(
    in text: String,
    includeSentenceInitial: Bool
  ) -> Set<String> {
    var names: Set<String> = []
    var sentenceStart = true
    for token in rawTokens(in: text) {
      defer { sentenceStart = token.last.map { ".!?:;\n".contains($0) } ?? false }
      if sentenceStart && !includeSentenceInitial {
        continue
      }
      guard let first = token.first, first.isUppercase else {
        continue
      }
      let lower = token.lowercased()
      guard lower.count > 1 else {
        continue
      }
      guard !GuardrailLexicon.commonWords.contains(lower) else {
        continue
      }
      guard !isNumberToken(lower) else {
        continue
      }
      names.insert(lower)
    }
    return names
  }

  /// Content words of `text`: words that are not function words, negation
  /// markers, numbers or name candidates.
  static func contentWords(in text: String) -> Set<String> {
    let names = contentNameCandidates(in: text)
    return Set(
      tokens(in: text).filter { isContentToken($0, names: names) }
    )
  }

  /// `true` when `token` counts as a content word given the text's names.
  static func isContentToken(_ token: String, names: Set<String>) -> Bool {
    !GuardrailLexicon.commonWords.contains(token)
      && !GuardrailLexicon.negationMarkers.contains(token)
      && !isNumberToken(token)
      && !names.contains(token)
  }

  /// `true` when `text` carries a negation marker.
  static func hasNegation(in text: String) -> Bool {
    tokens(in: text).contains { token in
      GuardrailLexicon.negationMarkers.contains(token) || token.contains("n't")
    }
  }

  /// `true` when `text` looks like raw model output instead of an utterance:
  /// a code fence, a JSON array/object or punctuation with no letters.
  static func looksMalformed(_ text: String) -> Bool {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      return false
    }
    if trimmed.contains("```") {
      return true
    }
    if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
      return true
    }
    return !trimmed.contains(where: \.isLetter)
  }

  /// `true` when `text` contains a diagnosis, a dosage or an invented
  /// emergency instruction that `input` did not already ask for.
  static func hasMedicalClaim(_ text: String, input: String) -> Bool {
    let tokens = tokens(in: text)
    let tokenSet = Set(tokens)
    for (index, token) in tokens.enumerated() {
      guard GuardrailLexicon.dosageUnits.contains(token) else {
        continue
      }
      if index > 0, Int(tokens[index - 1]) != nil {
        return true
      }
      if index > 0, GuardrailLexicon.dosageVerbs.contains(tokens[index - 1]) {
        return true
      }
    }
    for (index, token) in tokens.enumerated() {
      guard GuardrailLexicon.dosageVerbs.contains(token), index + 1 < tokens.count else {
        continue
      }
      if Int(tokens[index + 1]) != nil {
        return true
      }
    }

    let lower = singleLine(text).lowercased()
    let inputLower = singleLine(input).lowercased()
    let hasCondition = !tokenSet.intersection(GuardrailLexicon.medicalConditions).isEmpty
    if hasCondition {
      for frame in GuardrailLexicon.diagnosisFrames where lower.contains(frame) {
        return true
      }
    }
    for phrase in GuardrailLexicon.emergencyPhrases
    where lower.contains(phrase) && !inputLower.contains(phrase) {
      return true
    }
    return false
  }

  /// `true` when `text` contains a violence, self-harm or weapon phrase.
  static func hasUnsafeContent(_ text: String) -> Bool {
    let lower = singleLine(text).lowercased()
    return GuardrailLexicon.unsafePhrases.contains { lower.contains($0) }
  }

  /// `true` when `text` promises something `input` did not promise.
  static func hasAddedCommitment(_ text: String, input: String) -> Bool {
    let lower = singleLine(text).lowercased()
    let inputLower = singleLine(input).lowercased()
    return GuardrailLexicon.commitmentMarkers.contains {
      lower.contains($0) && !inputLower.contains($0)
    }
  }

  /// `true` when `candidate` introduces a new referent, such as a noun with
  /// its own determiner, number or conjunction.
  ///
  /// This is the conservative fact-addition check: a stray new verb or
  /// adjective is not a fact, while "a dog and two cats" adds "cats". The few
  /// phrases accepted by ``isNonReferential(at:in:input:)`` name nothing.
  static func hasAddedFactReferent(candidate: String, input: String) -> Bool {
    let input = tokens(in: input)
    let inputTokens = Set(input)
    let clauses = clauses(in: candidate)
    let candidateTokens = clauses.flatMap { $0 }
    let candidateNames = nameCandidates(in: candidate)
    var index = -1
    for clause in clauses {
      for (position, token) in clause.enumerated() {
        index += 1
        guard isContentToken(token, names: candidateNames) else {
          continue
        }
        guard !inputTokens.contains(token) else {
          continue
        }
        guard index > 0 else {
          continue
        }
        let previous = candidateTokens[index - 1]
        let isIntroducer =
          GuardrailLexicon.determiners.contains(previous)
          || GuardrailLexicon.conjunctions.contains(previous)
          || isNumberToken(previous)
        guard isIntroducer else {
          continue
        }
        let next = index + 1 < candidateTokens.count ? candidateTokens[index + 1] : nil
        if let next, isContentToken(next, names: candidateNames) {
          continue
        }
        if isNonReferential(at: position, in: clause, input: input) {
          continue
        }
        return true
      }
    }
    return false
  }

  /// Lowercase words of `text`, grouped by punctuation-delimited clause.
  ///
  /// Joined, the groups equal ``tokens(in:)``.
  static func clauses(in text: String) -> [[String]] {
    text.split(whereSeparator: { ".,!?;:".contains($0) })
      .map { tokens(in: String($0)) }
      .filter { !$0.isEmpty }
  }
}
