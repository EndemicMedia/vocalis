import Foundation

/// Strings of the Urgent board and Show large, in the shipped locales. pt-BR
/// awaits native review (gate H3).
public struct UrgentStrings: Sendable {
  public let subtitle: String
  public let close: String
  public let stop: String
  public let showItLarge: String
  public let changePhrases: String
  public let phraseHint: String
  public let noPhrases: String
  public let loadError: String
  public let retry: String
  public let iSaidIt: String

  /// Creates the strings for `localeIdentifier`. `nil` follows the system's
  /// preferred languages.
  public init(localeIdentifier: String? = nil) {
    let text = TalkStrings(localeIdentifier: localeIdentifier)
    subtitle = text(
      "Tap one and Vocalis says it out loud, here. It does not call anyone.",
      "Toque em uma e o Vocalis diz em voz alta, aqui. Não liga para ninguém.")
    close = text("Close", "Fechar")
    stop = text("Stop", "Parar")
    showItLarge = text("Show it large", "Mostrar grande")
    changePhrases = text("Change these phrases", "Mudar estas frases")
    phraseHint = text("Says this sentence out loud.", "Fala esta frase em voz alta.")
    noPhrases = text("No urgent phrases", "Nenhuma frase urgente")
    loadError = text(
      "Could not open the urgent phrases.", "Não foi possível abrir as frases urgentes.")
    retry = text("Try again", "Tentar de novo")
    iSaidIt = text("I said it", "Eu disse")
  }
}
