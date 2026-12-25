import Foundation
import VocalisContracts
import VocalisDesignSystem

/// Words of the newer Settings sections, first run and the storage screen,
/// written inline at the call site like ``TalkStrings``: English and pt-BR
/// together, other languages from the `Inline` table, then English.
public struct SetupStrings: Sendable {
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

  /// `17` section 7.6, shown at set-up and in Settings.
  var microphoneNotice: String {
    self(
      "The microphone is on while listening is on. Nothing leaves this iPad. Listening stops when Vocalis is not in front.",
      "O microfone fica ligado enquanto a escuta está ligada. Nada sai deste iPad. A escuta para quando o Vocalis não está na tela."
    )
  }

  func title(of level: ReadingLevel) -> String {
    switch level {
    case .simple: self("Simple", "Simples")
    case .standard: self("Standard", "Padrão")
    }
  }

  func detail(of level: ReadingLevel) -> String {
    switch level {
    case .simple:
      self(
        "Listening, what was said and your answer. Vocalis does not read the conversation.",
        "A escuta, o que foi dito e a sua resposta. O Vocalis não interpreta a conversa.")
    case .standard:
      self(
        "Also tone, style and help. Vocalis reads the conversation to do this.",
        "Também tom, estilo e ajuda. Para isso o Vocalis interpreta a conversa.")
    }
  }

  var readingDisclaimer: String {
    self(
      "This describes the conversation, never judges a person, and can be wrong.",
      "Isto descreve a conversa, nunca julga uma pessoa e pode errar.")
  }

  func modelStatus(_ availability: OnDeviceModelAvailability?) -> String {
    switch availability {
    case nil: self("Status not known yet.", "Situação ainda desconhecida.")
    case .available:
      self(
        "Ready, works offline. No download needed.",
        "Pronto, funciona sem internet. Nada para baixar.")
    case .unavailable(.appleIntelligenceOff):
      self(
        "Apple Intelligence is off. Turn it on in iPad Settings.",
        "A Apple Intelligence está desligada. Ligue nos Ajustes do iPad.")
    case .unavailable(.modelNotReady):
      self(
        "The model is not ready yet. Try again later.",
        "O modelo ainda não está pronto. Tente mais tarde.")
    case .unavailable(.unsupportedLanguage):
      self(
        "The model does not work in this language.",
        "O modelo não funciona neste idioma.")
    case .unavailable:
      self("Not supported on this iPad.", "Não disponível neste iPad.")
    }
  }

  var worksWithoutModel: String {
    self(
      "Phrases, typing, History and speaking aloud work without it.",
      "Frases, digitação, Histórico e fala em voz alta funcionam sem ele.")
  }
}
