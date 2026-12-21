import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

/// Key coverage and mapping tests of the phrase-speak strings (V3-T05). The
/// shell key-coverage tests already require every ``PhraseSpeakStringKey/all``
/// entry in both locales; these tests pin the voice notices and language names.
@Suite("PhraseSpeakStrings")
struct PhraseSpeakStringsTests {
  static let locales = ["en", "pt-BR"]

  @Test(arguments: locales)
  func everyPhraseSpeakKeyResolvesToNonEmptyText(locale: String) {
    let strings = PhraseSpeakStrings(localeIdentifier: locale)
    for key in PhraseSpeakStringKey.all {
      let text = strings.string(key)
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(text != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) cannot resolve \(key)")
    }
  }

  @Test func phraseSpeakKeysAreUniqueAndPartOfShellKeys() {
    #expect(Set(PhraseSpeakStringKey.all).count == PhraseSpeakStringKey.all.count)
    #expect(Set(ShellStringKey.all).isSuperset(of: PhraseSpeakStringKey.all))
  }

  @Test func portugueseDiffersFromEnglish() {
    let english = PhraseSpeakStrings(localeIdentifier: "en")
    let portuguese = PhraseSpeakStrings(localeIdentifier: "pt-BR")
    #expect(english.title == "Speak phrase")
    #expect(portuguese.title == "Falar frase")
    for key in PhraseSpeakStringKey.all {
      #expect(
        english.string(key) != portuguese.string(key),
        "\(key) is identical in en and pt-BR")
    }
  }

  @Test func fallbackNoticeNamesLanguageAndVoice() {
    let english = PhraseSpeakStrings(localeIdentifier: "en")
    let text = english.voiceFallbackText(
      language: .brazilianPortuguese, voiceName: "Samantha")
    #expect(text.contains("Portuguese (Brazil)"))
    #expect(text.contains("Samantha"))
    #expect(!text.contains("%@"))

    let portuguese = PhraseSpeakStrings(localeIdentifier: "pt-BR")
    let localText = portuguese.voiceFallbackText(
      language: .brazilianPortuguese, voiceName: "Samantha")
    #expect(localText.contains("Português (Brasil)"))
    #expect(localText.contains("Samantha"))
    #expect(localText != text)
  }

  @Test func noVoiceNoticeIsPlainLanguageAndLocalized() {
    let english = PhraseSpeakStrings(localeIdentifier: "en")
    let portuguese = PhraseSpeakStrings(localeIdentifier: "pt-BR")
    #expect(english.noVoiceText(language: .brazilianPortuguese).contains("Portuguese (Brazil)"))
    #expect(portuguese.noVoiceText(language: .brazilianPortuguese).contains("Português (Brasil)"))
    #expect(!english.noVoiceText(language: .english).contains("%@"))
    #expect(
      english.noVoiceText(language: .english)
        != portuguese.noVoiceText(language: .english))
  }

  @Test func languageNameFallsBackToTheTag() {
    let strings = PhraseSpeakStrings(localeIdentifier: "en")
    #expect(strings.languageName(for: .english) == "English")
    #expect(strings.languageName(for: .brazilianPortuguese) == "Portuguese (Brazil)")
    let spanish = LanguageTag(rawValue: "es") ?? .english
    #expect(strings.languageName(for: spanish) == "es")
  }
}
