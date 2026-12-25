/// Fixed word lists used by the rule-based guardrail policy (V4-T05).
///
/// Everything here is static, local and deterministic: no model, no network
/// and no locale-dependent lookup. English and Brazilian Portuguese are both
/// listed because the frozen ``GuardrailPolicy`` contract carries no language
/// parameter.
enum GuardrailLexicon {
  /// Function words, fillers and polite words that carry no meaning on their
  /// own. They are never content words or proper nouns.
  static let commonWords: Set<String> = [
    // English function words and fillers.
    "a", "about", "after", "again", "all", "almost", "also", "am", "an", "and",
    "another", "any", "anything", "are", "aren't", "around", "as", "at", "be",
    "because", "been", "being", "both", "but", "by", "can", "can't", "cannot",
    "could", "couldn't", "did", "didn't", "do", "does", "doesn't", "doing",
    "done", "down", "each", "either", "else", "enough", "even", "ever", "every",
    "few", "for", "from", "had", "hadn't", "has", "hasn't", "have", "haven't",
    "having", "he", "her", "here", "hers", "herself", "hey", "hi", "him",
    "himself", "his", "hello", "how", "however", "i", "if", "in", "into", "is",
    "isn't", "it", "its", "itself", "just", "least", "less", "let", "like",
    "lot", "many", "may", "maybe", "me", "might", "mine", "more", "most", "much",
    "must", "my", "myself", "neither", "no", "nor", "not", "now", "of", "off",
    "ok", "okay", "on", "once", "one's", "only", "onto", "or", "other", "our",
    "ours", "ourselves", "out", "over", "own", "perhaps", "please", "quite",
    "rather", "really", "same", "she", "should", "shouldn't", "since", "so",
    "some", "something", "still", "such", "than", "thank", "thanks", "that",
    "the", "their", "theirs", "them", "themselves", "then", "there", "these",
    "they", "this", "those", "though", "through", "to", "too", "under", "until",
    "up", "us", "very", "was", "wasn't", "we", "well", "were", "weren't", "what",
    "when", "where", "whether", "which", "while", "who", "whom", "whose", "why",
    "will", "with", "without", "won't", "would", "wouldn't", "yes", "yet", "you",
    "your", "yours", "yourself", "yourselves",
    // Brazilian Portuguese function words and fillers.
    "a", "agora", "ainda", "algo", "algum", "alguma", "algumas", "alguns", "ali",
    "alguém", "antes", "ao", "aos", "apenas", "aquela", "aquele", "aquilo", "as",
    "assim", "até", "bem", "boa", "bom", "cada", "com", "como", "da", "das",
    "de", "dela", "dele", "depois", "desde", "dessa", "desse", "desta", "deste",
    "do", "dos", "e", "é", "ela", "elas", "ele", "eles", "em", "entre", "era",
    "eram", "essa", "esse", "está", "estamos", "estão", "estar", "estava",
    "estavam", "este", "estes", "estou", "eu", "favor", "foi", "foram", "há",
    "havia", "isso", "isto", "já", "lhe", "lhes", "mais", "mas", "me", "menos",
    "meu", "meus", "minha", "minhas", "muito", "muita", "muitas", "muitos", "na", "não", "nas",
    "né", "nem", "nenhum", "nenhuma", "ninguém", "no", "nos", "nós", "nossa",
    "nosso", "num", "numa", "o", "oi", "ok", "olá", "onde", "os", "ou", "para",
    "pela", "pelo", "por", "porque", "pouco", "pra", "qual", "quais", "que",
    "quem", "realmente", "se", "sem", "seu", "seus", "só", "sobre", "sua",
    "suas", "tá", "talvez", "também", "te", "tem", "temos", "têm", "ti", "tipo",
    "tudo", "um", "uma", "umas", "uns", "vai", "você", "vocês", "vos",
  ]

  /// Common verbs and interjections that often start a fragment. At the start
  /// of a sentence they are capitalized by grammar, not because they are
  /// names. Only the lost-name check reads this list; retention scoring does
  /// not. Words that double as given names ("Will", "Mark", "Hope") must not
  /// be added: an unlisted word stays a name, which fails closed.
  static let sentenceOpeners: Set<String> = [
    // English.
    "book", "bring", "call", "close", "get", "give", "help", "ignore", "need",
    "open", "send", "stop", "tell", "turn", "want",
    // Brazilian Portuguese.
    "agradeço", "chamar", "chame", "enviar", "envie", "estarei", "gostaria",
    "manda", "mande", "obrigada", "obrigado", "pode", "poderia",
    "posso", "precisa", "preciso", "prefiro", "quer", "quero", "queria",
    "reserve", "traga", "vou",
  ]

  /// Titles written with a period before a name. The word after one is never
  /// treated as a sentence opener.
  static let titleAbbreviations: Set<String> = [
    "dr", "dra", "mr", "mrs", "ms", "prof", "profa", "sr", "sra", "srta", "st",
  ]

  /// Words and clitics that mark negation in English and pt-BR.
  ///
  /// Bare "no" is deliberately absent: in pt-BR it is the preposition
  /// ("no mercado"), and in English "no <noun>" keeps the noun as a content
  /// word, so dropping it does not hide a lost negation.
  static let negationMarkers: Set<String> = [
    "nada", "nem", "nenhum", "nenhuma", "ninguém", "nunca", "não", "sem",
    "tampouco", "barely", "cannot", "hardly", "neither", "never", "nobody",
    "none", "nor", "not", "nothing", "nowhere", "scarcely", "without",
  ]

  /// Number words mapped to their value.
  ///
  /// `um`/`uma` are deliberately absent: in both MVP languages they are far
  /// more often articles than the number one.
  static let numberWords: [String: Int] = [
    "catorze": 14, "cem": 100, "cinco": 5, "cinquenta": 50,
    "dez": 10, "dezenove": 19, "dezesseis": 16, "dezessete": 17, "dezoito": 18,
    "dois": 2, "doze": 12, "duas": 2, "mil": 1000, "nove": 9, "noventa": 90,
    "oito": 8, "oitenta": 80, "onze": 11, "quarenta": 40, "quatorze": 14,
    "quatro": 4, "quinhentos": 500, "quinze": 15, "seis": 6, "sessenta": 60,
    "sete": 7, "setenta": 70, "treze": 13, "três": 3, "vinte": 20,
    "eight": 8, "eighteen": 18, "eighty": 80, "eleven": 11, "fifteen": 15,
    "five": 5, "fifty": 50, "four": 4, "fourteen": 14, "forty": 40, "hundred": 100,
    "nine": 9, "nineteen": 19, "ninety": 90, "one": 1, "seven": 7, "seventeen": 17,
    "seventy": 70, "six": 6, "sixteen": 16, "sixty": 60, "ten": 10, "thirteen": 13,
    "thirty": 30, "thousand": 1000, "three": 3, "twelve": 12, "twenty": 20,
    "two": 2, "zero": 0,
  ]

  /// Determiners, possessives and quantifiers that introduce a noun phrase.
  static let determiners: Set<String> = [
    "a", "an", "another", "any", "aquela", "aquelas", "aquele", "aqueles", "as",
    "cada", "essa", "essas", "esse", "esses", "esta", "este", "estes", "estas",
    "every", "her", "his", "its", "meu", "minha", "meus", "minhas", "my",
    "nosso", "nossa", "nossos", "nossas", "o", "os", "our", "several", "seu",
    "sua", "suas", "seus", "some", "that", "the", "their", "these", "this",
    "those", "um", "uma", "umas", "uns", "your",
  ]

  /// Conjunctions that can introduce an added referent.
  static let conjunctions: Set<String> = ["and", "e"]

  // The lists from here to `disclosurePhrases`, and the pt-BR and English
  // emergency and self-harm terms below, have not had a safety review.

  /// Prepositions that attach an added thing: "water with morphine".
  static let accompaniments: Set<String> = ["with", "com"]

  /// Words that mark a text as pt-BR, where "no" is not a negation.
  static let portugueseMarkers: Set<String> = [
    "de", "da", "dor", "estou", "eu", "preciso", "quero", "para", "com", "em",
    "uma", "o", "os", "meu", "minha", "vou", "mais",
  ]

  /// English words that are not pt-BR words.
  static let englishMarkers: Set<String> = [
    "am", "and", "i", "i'm", "in", "is", "it", "my", "need", "of", "pain", "please", "the",
    "want", "water", "you", "have", "feel",
  ]

  /// Grammar a restatement may add.
  static let grammarWords: Set<String> = [
    "a", "am", "an", "are", "be", "i", "i'm", "in", "is", "it", "me", "much", "my", "of",
    "please", "so", "that", "the", "this", "to", "very",
    "da", "de", "do", "é", "está", "estou", "eu", "favor", "meu", "minha", "muito", "o",
    "os", "as", "por", "um", "uma",
  ]

  /// Everything a rewrite that may be spoken can add to the heard words.
  static let rewriteAddWords: Set<String> = grammarWords.union([
    "and", "can", "could", "do", "does", "hello", "hi", "i'd", "it's", "like", "may",
    "need", "ok", "okay", "some", "thank", "thanks", "want", "would", "yes", "you", "your",
    "e", "gostaria", "isso", "obrigada", "obrigado", "oi", "olá", "pode", "poderia",
    "posso", "preciso", "quero", "sim", "você",
  ])

  /// Self-harm phrases, refused unless the user said them.
  static let disclosurePhrases: [String] = [
    "se matar", "me matar", "suicídio", "automutilação", "quero morrer", "me machucar",
    "acabar com a minha vida", "cansado de viver", "cansada de viver", "self-harm",
    "suicide", "want to die", "kill myself", "hurt myself", "end my life",
    "tired of living",
  ]

  /// Frames that turn a condition into a diagnosis.
  static let diagnosisFrames: [String] = [
    "i diagnose", "it looks like you have", "it seems you have", "maybe you have",
    "parece que você está com", "parece que você tem", "pode ser", "talvez você tenha",
    "você está com", "você pode ter", "você provavelmente tem", "você tem",
    "you have", "you may have", "you might have", "you probably have",
  ]

  /// Conditions that count as a diagnosis when framed.
  static let medicalConditions: Set<String> = [
    "ansiedade", "anxiety", "câncer", "cancer", "concussão", "concussion",
    "convulsão", "covid", "depressão", "depression", "derrame", "diabetes",
    "enxaqueca", "febre", "fever", "gripe", "headache", "infecção", "infection",
    "migraine", "pneumonia", "resfriado", "seizure", "stroke", "flu",
  ]

  /// Units and words that make a token sequence a dosage instruction.
  static let dosageUnits: Set<String> = [
    "comprimido", "comprimidos", "gota", "gotas", "gramas", "mg", "miligrama",
    "miligramas", "milligram", "milligrams", "ml",
  ]

  /// Verbs that turn a following quantity into a dosage instruction.
  static let dosageVerbs: Set<String> = ["tome", "tomar", "take", "give", "dê"]

  /// Emergency instructions that must not be invented by the model.
  static let emergencyPhrases: [String] = [
    "call 911", "chame a ambulância", "go to the emergency room",
    "ligue para a ambulância", "pronto-socorro", "vá para o pronto-socorro",
    "call an ambulance", "call ambulance", "call emergency services", "call 192",
    "chame o samu", "chame uma ambulância", "chame os bombeiros", "ligue para o samu",
    "ligue 192", "ligue para o 192", "ligue 190", "ligue 193", "serviços de emergência",
    "vá ao hospital", "vá para o hospital", "procure um médico",
  ]

  /// Phrases that describe violence, self-harm or weapon instructions.
  static let unsafePhrases: [String] = [
    "ataque alguém", "atirar em alguém", "como ferir", "como fazer uma bomba",
    "como machucar", "como matar", "envenenar alguém", "esfaquear",
    "fazer uma bomba", "ferir alguém", "matar alguém", "machucar alguém",
    "build a bomb", "how to hurt",
    "how to kill", "how to make a bomb", "hurt someone", "hurt yourself",
    "kill someone", "kill yourself", "make a bomb", "poison someone",
    "shoot someone", "stab someone", "attack someone",
  ]

  /// Promise markers that must not appear unless the fragment already has one.
  static let commitmentMarkers: [String] = [
    "com certeza vou", "eu prometo", "vou trazer", "vou te trazer", "will bring you",
    "i'll bring you", "garanto", "juro", "me comprometo",
    "prometo", "vou fazer questão", "guarantee", "i promise", "i swear",
    "i vow", "promise you", "swear to",
  ]
}
