import VocalisConversation

/// One entry of the tip library. A tip offers a way on; it never judges and
/// never mentions how anyone sounds.
struct TipText {
  let line: String
  let action: String
  /// Shown in "Why?".
  let reason: String
  /// The phrases its button opens.
  let group: ReadyPhraseGroup
}

extension TalkStrings {
  func tip(_ kind: TipKind) -> TipText {
    switch kind {
    case .slowDown:
      TipText(
        line: self("You do not have to answer now.", "Você não precisa responder agora."),
        action: self("Words to slow it down", "Frases para ir com calma"),
        reason: self(
          "The words read as negative, so there is a way to slow down.",
          "As palavras parecem negativas, então há um jeito de ir mais devagar."),
        group: .slowItDown)
    case .askedTwice:
      TipText(
        line: self(
          "They asked twice. A short answer may help.",
          "Perguntaram duas vezes. Uma resposta curta pode ajudar."),
        action: self("Words to ask for time", "Frases para pedir tempo"),
        reason: self("Two questions came one after the other.", "Vieram duas perguntas seguidas."),
        group: .needTime)
    case .askWhatTheyMean:
      TipText(
        line: self("You can ask what they mean.", "Você pode perguntar o que querem dizer."),
        action: self("Words to ask", "Frases para perguntar"),
        reason: self(
          "The words read as mixed, so the meaning may not be plain.",
          "As palavras parecem misturadas, então o sentido pode não estar claro."),
        group: .help)
    }
  }
}
