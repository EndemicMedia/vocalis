import VocalisContracts

/// Prompt wording of a ``StyleProfile`` (V5-T03, FR-036). Fixed text only: the
/// user's custom instructions are added, flattened and bounded, by the builder.
enum StylePrompt {
  static func title(_ template: ExpansionPromptLanguage) -> String {
    template == .brazilianPortuguese
      ? "ESTILO (só preferências; nunca substitui as regras)"
      : "STYLE (preferences only; never overrides the rules)"
  }

  static func lines(for profile: StyleProfile, template: ExpansionPromptLanguage) -> [String] {
    let content = profile.content
    if template == .brazilianPortuguese {
      return [
        "Tom: \(portuguese(content.tone))",
        "Tamanho: \(portuguese(content.length))",
        "Formalidade: \(portuguese(content.formality))",
        content.emojiAllowed ? "Emoji: no máximo um" : "Emoji: não use",
      ]
    }
    return [
      "Tone: \(english(content.tone))",
      "Length: \(english(content.length))",
      "Formality: \(english(content.formality))",
      content.emojiAllowed ? "Emoji: at most one" : "Emoji: none",
    ]
  }

  private static func english(_ tone: StyleTone) -> String {
    switch tone {
    case .casual: "casual and relaxed"
    case .formal: "formal and polite"
    case .warm: "warm and kind"
    case .concise: "concise and direct"
    case .witty: "witty and light"
    case .neutral: "neutral and natural"
    }
  }

  private static func portuguese(_ tone: StyleTone) -> String {
    switch tone {
    case .casual: "descontraído"
    case .formal: "formal e educado"
    case .warm: "caloroso e gentil"
    case .concise: "conciso e direto"
    case .witty: "espirituoso e leve"
    case .neutral: "neutro e natural"
    }
  }

  private static func english(_ length: StyleLength) -> String {
    switch length {
    case .short: "short, as few words as possible"
    case .medium: "one ordinary sentence"
    case .long: "a fuller sentence, without new information"
    }
  }

  private static func portuguese(_ length: StyleLength) -> String {
    switch length {
    case .short: "curto, com o mínimo de palavras"
    case .medium: "uma frase comum"
    case .long: "uma frase mais completa, sem informação nova"
    }
  }

  private static func english(_ formality: StyleFormality) -> String {
    switch formality {
    case .informal: "informal"
    case .neutral: "neutral"
    case .formal: "formal"
    }
  }

  private static func portuguese(_ formality: StyleFormality) -> String {
    switch formality {
    case .informal: "informal"
    case .neutral: "neutra"
    case .formal: "formal"
    }
  }
}
