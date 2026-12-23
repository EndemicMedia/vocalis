import VocalisContracts

/// The fixed words of an exported file, in the language of the export.
///
/// The Brazilian Portuguese wording needs a native review.
public struct ConversationExportStrings: Hashable, Sendable {
  public var conversationTitle: String
  public var singlePhrasesTitle: String
  public var summaryHeading: String
  public var summaryNote: String
  public var topicHeading: String
  public var agreedHeading: String
  public var promisedHeading: String
  public var openHeading: String
  public var saidHeading: String
  public var othersNotKept: String
  public var ownWordsLabel: String
  public var ownVoiceLabel: String
  public var fileNameStem: String

  public static let english = ConversationExportStrings(
    conversationTitle: "Conversation",
    singlePhrasesTitle: "Single phrases",
    summaryHeading: "Summary",
    summaryNote: "Made by Vocalis on this iPad. It may be wrong.",
    topicHeading: "What it was about",
    agreedHeading: "What was agreed",
    promisedHeading: "What you said you would do",
    openHeading: "Still open",
    saidHeading: "What you said",
    othersNotKept: "Other people's words are not kept.",
    ownWordsLabel: "My words",
    ownVoiceLabel: "said in your own voice",
    fileNameStem: "Vocalis conversation"
  )

  public static let brazilianPortuguese = ConversationExportStrings(
    conversationTitle: "Conversa",
    singlePhrasesTitle: "Frases soltas",
    summaryHeading: "Resumo",
    summaryNote: "Feito pelo Vocalis neste iPad. Pode conter erros.",
    topicHeading: "Sobre o que foi",
    agreedHeading: "O que foi combinado",
    promisedHeading: "O que você disse que faria",
    openHeading: "Ainda em aberto",
    saidHeading: "O que você disse",
    othersNotKept: "As palavras das outras pessoas não são guardadas.",
    ownWordsLabel: "Minhas palavras",
    ownVoiceLabel: "dito com a sua própria voz",
    fileNameStem: "Conversa Vocalis"
  )

  /// Portuguese for any `pt` tag, English otherwise.
  public static func strings(for language: LanguageTag) -> ConversationExportStrings {
    language.rawValue.split(separator: "-").first == "pt" ? .brazilianPortuguese : .english
  }
}
