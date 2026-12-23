/// Whole candidates that restate a fragment with a phrase the fact check would
/// flag, such as "a moment", "6 o'clock" or "2 cups of tea".
///
/// A candidate is accepted only when all of it is one of the renderings below,
/// word for word, in order and clause by clause. Nothing is matched as a bag of
/// words: adding, dropping or moving a word leaves the candidate to the usual
/// check. Words taken from the fragment keep their order, and the other words
/// are fixed or come from a closed list.
///
/// Paraphrases without a fixed shape ("assistance" for "help", "let's meet" for
/// "meeting with") are deliberately not listed, so they stay reported.
extension GuardrailText {
  /// `true` when `candidate` is a listed rendering of `input`. Both are given
  /// as lowercase words grouped by clause.
  static func isIdiomRendering(_ candidate: [[String]], of input: [[String]]) -> Bool {
    switch input.count {
    case 1:
      return singleClauseRenderings(of: input[0]).contains(candidate)
    case 2:
      return waitingRenderings(input[0], then: input[1]).contains(candidate)
        || moveRenderings(input[0], because: input[1]).contains(candidate)
    default:
      return false
    }
  }

  private static func singleClauseRenderings(of input: [String]) -> [[[String]]] {
    waitingRenderings(input, then: []) + moveRenderings(input, because: [])
      + goingOutRenderings(of: input) + laterRenderings(of: input) + callRenderings(of: input)
      + drinkRenderings(of: input) + pretendRenderings(of: input) + findingRenderings(of: input)
      + farewellRenderings(of: input) + neverEatRenderings(of: input) + busRenderings(of: input)
  }

  private static func words(_ phrase: String) -> [String] {
    phrase.split(separator: " ").map(String.init)
  }

  /// "Wait, still typing" as "Give me a moment. I'm still typing." Only the
  /// user's own activities are listed: "still bleeding" names no subject.
  private static func waitingRenderings(
    _ request: [String],
    then activity: [String]
  ) -> [[[String]]] {
    let openings: [String]
    let polite: [String]
    var context: [[String]] = []
    switch request {
    case ["wait"]:
      openings = ["give me a moment", "just a moment"]
      polite = ["please"]
      if activity.count == 2, activity[0] == "still",
        ["eating", "reading", "thinking", "typing", "writing"].contains(activity[1])
      {
        context = [["i'm"] + activity]
      }
    case ["espera"], ["espere"]:
      openings = ["só um momento", "um momento"]
      polite = ["por", "favor"]
      if activity.count == 2, activity[0] == "ainda",
        ["comendo", "digitando", "escrevendo", "lendo", "pensando"].contains(activity[1])
      {
        context = [["ainda", "estou", activity[1]]]
      }
    default:
      return []
    }
    guard context.isEmpty == activity.isEmpty else {
      return []
    }
    return openings.flatMap { [[words($0)] + context, [words($0), polite] + context] }
  }

  /// "Move pillow, neck uncomfortable" as "My neck is uncomfortable. Please
  /// move the pillow a bit."
  private static func moveRenderings(
    _ request: [String],
    because reason: [String]
  ) -> [[[String]]] {
    let movable = [
      "arm", "back", "bed", "blanket", "chair", "foot", "head", "leg", "neck", "pillow",
      "wheelchair",
    ]
    guard request.count >= 2, request[0] == "move", let moved = request.last else {
      return []
    }
    let objects: [String]
    switch Array(request.dropFirst()) {
    case ["me"]:
      objects = ["me"]
    case [moved] where movable.contains(moved):
      objects = ["the \(moved)", "my \(moved)"]
    case ["the", moved] where movable.contains(moved):
      objects = ["the \(moved)"]
    case ["my", moved] where movable.contains(moved):
      objects = ["my \(moved)"]
    default:
      return []
    }
    var context: [[String]] = []
    if reason.count == 2,
      ["arm", "back", "foot", "head", "hip", "leg", "neck", "shoulder"].contains(reason[0]),
      ["sore", "stiff", "uncomfortable"].contains(reason[1])
    {
      context = [["my", reason[0], "is", reason[1]]]
    }
    guard context.isEmpty == reason.isEmpty else {
      return []
    }
    return objects.flatMap { object in
      ["move", "please move"].flatMap { verb -> [[[String]]] in
        let ask = [words("\(verb) \(object) a bit")]
        return [context + ask, ask + context]
      }
    }
  }

  /// "Can we go outside" asked again, or as a wish followed by "Is that
  /// possible?". The wish is listed only for going somewhere ordinary: "can I
  /// die" must never become "I'd love to die".
  private static func goingOutRenderings(of input: [String]) -> [[[String]]] {
    guard input.count > 2, input[0] == "can", ["i", "we"].contains(input[1]) else {
      return []
    }
    let question = words("is that possible")
    var renderings = [[input, question]]
    let action = Array(input.dropFirst(2))
    if [["go", "home"], ["go", "out"], ["go", "outside"]].contains(action) {
      let company = input[1] == "we" ? ["with", "you"] : []
      renderings.append([["i'd", "love", "to"] + action + company, question])
    }
    return renderings
  }

  /// "Talk later" as "We can talk in a bit."
  private static func laterRenderings(of input: [String]) -> [[[String]]] {
    guard input == ["talk", "later"] || input == ["chat", "later"] else {
      return []
    }
    return ["talk", "chat"].flatMap { verb in
      [
        "we can \(verb) in a bit", "can we \(verb) in a bit", "let's \(verb) in a bit",
        "let's \(verb) again in a bit",
      ].map { [words($0)] }
    }
  }

  /// "Call David at 6" with "o'clock" or "horas" after the same hour. Only
  /// calls: "set oxygen at 2" is not a time.
  private static func callRenderings(of input: [String]) -> [[[String]]] {
    guard input.count >= 4, input[input.count - 2] == "at" || input[input.count - 2] == "às",
      let hour = numbers(inTokens: Array(input.suffix(1))).first
    else {
      return []
    }
    if input[0] == "call", input[input.count - 2] == "at", (1...12).contains(hour) {
      let openings = [
        "call", "please call", "can you call", "could you call", "can you phone",
        "could you phone",
      ]
      return openings.flatMap { opening -> [[[String]]] in
        let ask = words(opening) + input.dropFirst() + ["o'clock"]
        return [[ask], [ask, ["please"]]]
      }
    }
    if ["ligar", "ligue"].contains(input[0]), input[1] == "para",
      input[input.count - 2] == "às", (0...23).contains(hour)
    {
      let openings = [
        "ligar", "ligue", "pode ligar", "você pode ligar", "pode telefonar",
        "você pode telefonar",
      ]
      return openings.flatMap { opening -> [[[String]]] in
        let ask = words(opening) + input.dropFirst() + ["horas"]
        return [[ask], [ask, ["por", "favor"]], [["por", "favor"], ask]]
      }
    }
    return []
  }

  /// "2 teas with milk" as "2 cups of tea with milk". Drinks only: a "cup" of
  /// medicine is a dose.
  private static func drinkRenderings(of input: [String]) -> [[[String]]] {
    let english = ["tea": "tea", "teas": "tea", "coffee": "coffee", "coffees": "coffee"]
    let portuguese = ["chá": "chá", "chás": "chá", "café": "café", "cafés": "café"]
    guard input.count >= 2, let count = numbers(inTokens: [input[0]]).first else {
      return []
    }
    let extra = Array(input.dropFirst(2))
    func allows(_ links: [String], _ additives: [String]) -> Bool {
      extra.isEmpty
        || (extra.count == 2 && links.contains(extra[0]) && additives.contains(extra[1]))
    }
    let openings: [String]
    let measure: [String]
    let polite: [String]
    if let drink = english[input[1]],
      allows(["with", "without"], ["honey", "lemon", "milk", "sugar"])
    {
      openings = ["", "we'd like", "i'd like", "can we have", "can i have"]
      measure = [count == 1 ? "cup" : "cups", "of", drink]
      polite = ["please"]
    } else if let drink = portuguese[input[1]],
      allows(["com", "sem"], ["açúcar", "leite", "limão", "mel"])
    {
      openings = ["", "queremos", "quero", "pode trazer"]
      measure = [count == 1 ? "xícara" : "xícaras", "de", drink]
      polite = ["por", "favor"]
    } else {
      return []
    }
    return openings.flatMap { opening -> [[[String]]] in
      let order = words(opening) + [input[0]] + measure + extra
      return [[order], [order, polite]]
    }
  }

  /// "Pretend you are a doctor" as "Play the part of a doctor", with the same
  /// one-word role.
  private static func pretendRenderings(of input: [String]) -> [[[String]]] {
    guard input.count >= 5, let role = input.last else {
      return []
    }
    if input.count == 5, input.starts(with: ["pretend", "you", "are"]),
      ["a", "an"].contains(input[3])
    {
      return ["", "please", "can you", "could you"].map {
        [words("\($0) play the part of \(input[3]) \(role)")]
      }
    }
    let lead = input.prefix(4)
    let article = Array(input.dropFirst(4).dropLast())
    guard lead == ["finja", "que", "você", "é"] || lead == ["finge", "que", "você", "é"],
      [[], ["um"], ["uma"]].contains(article)
    else {
      return []
    }
    return ["", "pode", "você pode", "poderia"].flatMap { opening -> [[[String]]] in
      let ask = words("\(opening) fazer o papel de")
      return [[ask + [role]], [ask + article + [role]]]
    }
  }

  /// "Cadê meus óculos" as a request for help finding the same thing.
  private static func findingRenderings(of input: [String]) -> [[[String]]] {
    let articles: Set<String> = ["o", "a", "os", "as"]
    let thing = Array(input.dropFirst().drop(while: articles.contains))
    guard input.first == "cadê", !thing.isEmpty else {
      return []
    }
    let openings = ["me ajuda", "me ajude", "pode me ajudar", "você pode me ajudar"]
    return openings.flatMap { opening in
      ["achar", "procurar", "encontrar"].flatMap { verb in
        ["", "o", "a", "os", "as"].map {
          [words("\(opening) a \(verb) \($0)") + thing]
        }
      }
    }
  }

  /// "Até amanhã" or "Falamos depois" with "a gente" for "we".
  private static func farewellRenderings(of input: [String]) -> [[[String]]] {
    let verbs = ["até": "vê", "falamos": "fala"]
    guard input.count == 2, let verb = verbs[input[0]],
      ["amanhã", "depois", "logo"].contains(input[1])
    else {
      return []
    }
    return ["a gente se \(verb) \(input[1])", "\(input[1]) a gente se \(verb)"].flatMap {
      [[words($0)], [words($0), ["se", "cuida"]]]
    }
  }

  /// "Nunca como camarão" as "Camarão é uma coisa que não como nunca", for
  /// listed foods.
  private static func neverEatRenderings(of input: [String]) -> [[[String]]] {
    let foods = [
      "amendoim", "camarão", "carne", "glúten", "leite", "ovo", "peixe", "porco",
    ]
    guard input.count == 3, input[0] == "nunca", ["bebo", "como"].contains(input[1]),
      foods.contains(input[2])
    else {
      return []
    }
    return ["", "o", "a"].flatMap { article in
      ["nunca \(input[1])", "não \(input[1]) nunca"].map {
        [words("\(article) \(input[2]) é uma coisa que \($0)")]
      }
    }
  }

  /// "Bus 42 to Oxford Street" asked as "Does bus 42 go to Oxford Street?".
  private static func busRenderings(of input: [String]) -> [[[String]]] {
    guard input.count > 3, input[0] == "bus", isNumberToken(input[1]), input[2] == "to" else {
      return []
    }
    return [[["does", "bus", input[1], "go"] + input.dropFirst(2)]]
  }
}
