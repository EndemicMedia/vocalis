import Foundation

/// A fixed sentence offered in "Say a phrase".
public struct TalkPhrase: Identifiable, Hashable, Sendable {
  public let id: String
  public let text: String

  public init(id: String, text: String) {
    self.id = id
    self.text = text
  }
}

/// Words of the Talk screen, in the shipped locales (en and pt-BR). Each call
/// site gives both, so neither can be forgotten.
public struct TalkStrings: Sendable {
  public let isPortuguese: Bool

  /// `nil` follows the system's preferred languages.
  public init(localeIdentifier: String? = nil) {
    let identifier = localeIdentifier ?? Locale.preferredLanguages.first ?? "en"
    isPortuguese = identifier.lowercased().hasPrefix("pt")
  }

  public func callAsFunction(_ english: String, _ portuguese: String) -> String {
    isPortuguese ? portuguese : english
  }

  var yes: String { self("Yes.", "Sim.") }
  var no: String { self("No.", "Não.") }
  var dontKnow: String { self("I don't know.", "Não sei.") }
  var sayItAnotherWay: String {
    self("Can you say that another way?", "Pode dizer de outro jeito?")
  }
  var needAMoment: String { self("I need a moment.", "Preciso de um momento.") }
  var iWillType: String { self("I can hear you. I will type.", "Eu ouço você. Vou digitar.") }

  /// The phrases shown until the app passes the user's own.
  public var defaultPhrases: [TalkPhrase] {
    [
      TalkPhrase(
        id: "slow-down", text: self("Can we slow down, please?", "Podemos ir mais devagar?")),
      TalkPhrase(
        id: "give-time", text: self("Please give me time.", "Por favor, me dê um tempo.")),
      TalkPhrase(
        id: "not-ok", text: self("I am not comfortable with that.", "Não me sinto bem com isso.")),
      TalkPhrase(id: "leave", text: self("I have to go now.", "Preciso ir agora.")),
      TalkPhrase(
        id: "came-out-wrong", text: self("That came out wrong.", "Isso saiu errado.")),
      TalkPhrase(id: "help", text: self("I need help, please.", "Preciso de ajuda, por favor.")),
    ]
  }
}
