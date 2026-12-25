import Foundation
import VocalisContracts
import VocalisDesignSystem

/// A fixed sentence offered in "Say a phrase".
public struct TalkPhrase: Identifiable, Hashable, Sendable {
  public let id: String
  public let text: String

  public init(id: String, text: String) {
    self.id = id
    self.text = text
  }
}

/// Words written inline at the call site. Each one gives English and pt-BR, so
/// neither can be forgotten. Other languages come from the `Inline` table,
/// keyed by the English text, and fall back to English.
public struct TalkStrings: Sendable {
  private let isPortuguese: Bool
  private let translations: ShellStrings

  /// `nil` follows the system's preferred languages.
  public init(localeIdentifier: String? = nil) {
    let identifier = localeIdentifier ?? Locale.preferredLanguages.first ?? "en"
    isPortuguese = identifier.lowercased().hasPrefix("pt")
    translations = ShellStrings(localeIdentifier: identifier)
  }

  public func callAsFunction(_ english: String, _ portuguese: String) -> String {
    isPortuguese ? portuguese : translations.translation(ofEnglish: english)
  }

  /// A format string filled with `arguments`.
  public func format(_ english: String, _ portuguese: String, _ arguments: any CVarArg...) -> String
  {
    String(format: self(english, portuguese), arguments: arguments)
  }

  var yes: String { self("Yes.", "Sim.") }
  var no: String { self("No.", "Não.") }
  var dontKnow: String { self("I don't know.", "Não sei.") }
  var sayItAnotherWay: String {
    self("Can you say that another way?", "Pode dizer de outro jeito?")
  }
  var needAMoment: String { self("I need a moment.", "Preciso de um momento.") }
  var iWillType: String { self("I can hear you. I will type.", "Eu ouço você. Vou digitar.") }

  /// How a sentence may sound to the others: the closed list of `18` section
  /// 7.2. It describes the sentence, never the user.
  func impression(_ impression: ReplyImpression) -> String {
    switch impression {
    case .clearPolite: self("Sounds clear and polite", "Soa claro e educado")
    case .direct: self("Sounds direct", "Soa direto")
    case .warm: self("Sounds warm", "Soa caloroso")
    case .short: self("Sounds short", "Soa curto")
    case .maySoundSharp: self("May sound sharp", "Pode soar seco")
    }
  }
}
