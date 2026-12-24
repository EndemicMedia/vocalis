import Foundation

/// Strings of the Urgent board and Show large, in the shipped locales (en and
/// pt-BR). Like ``CopySentenceStrings``, they live here until they move to the
/// shared string tables. pt-BR awaits native review (gate H3).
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
    let identifier = localeIdentifier ?? Locale.preferredLanguages.first ?? "en"
    if identifier.lowercased().hasPrefix("pt") {
      subtitle = "Toque em uma e o Vocalis diz em voz alta, aqui. Não liga para ninguém."
      close = "Fechar"
      stop = "Parar"
      showItLarge = "Mostrar grande"
      changePhrases = "Mudar estas frases"
      phraseHint = "Fala esta frase em voz alta."
      noPhrases = "Nenhuma frase urgente"
      loadError = "Não foi possível abrir as frases urgentes."
      retry = "Tentar de novo"
      iSaidIt = "Eu disse"
    } else {
      subtitle = "Tap one and Vocalis says it out loud, here. It does not call anyone."
      close = "Close"
      stop = "Stop"
      showItLarge = "Show it large"
      changePhrases = "Change these phrases"
      phraseHint = "Says this sentence out loud."
      noPhrases = "No urgent phrases"
      loadError = "Could not open the urgent phrases."
      retry = "Try again"
      iSaidIt = "I said it"
    }
  }
}
