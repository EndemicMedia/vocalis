import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisTestSupport

/// String and identifier tests of the speech settings (V3-T06). The tables
/// must be complete in both shipped locales; the pt-BR checks are spot checks,
/// not the native review (H3).
@Suite("TTSSettingsStrings")
struct TTSSettingsStringsTests {
  @Test(arguments: ["en", "pt-BR"])
  func everyKeyResolves(locale: String) {
    let strings = TTSSettingsStrings(localeIdentifier: locale)
    for key in TTSSettingsStringKey.all {
      #expect(strings.string(key) != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) does not resolve \(key)")
    }
  }

  @Test func portugueseSpotCheckDiffersFromEnglish() {
    let english = TTSSettingsStrings(localeIdentifier: "en")
    let portuguese = TTSSettingsStrings(localeIdentifier: "pt-BR")
    #expect(english.sectionTitle == "Speech")
    #expect(portuguese.sectionTitle == "Fala")
    #expect(portuguese.rateLabel == "Velocidade da fala")
    #expect(portuguese.pitchLabel == "Tom")
    #expect(portuguese.previewAction == "Testar voz")
  }

  @Test func voiceDisplayNameAddsQualityTier() {
    let strings = TTSSettingsStrings(localeIdentifier: "en")
    #expect(
      strings.voiceDisplayName(TTSFixtures.englishPremium)
        == "Samantha Premium (Premium)")
    #expect(strings.voiceDisplayName(TTSFixtures.englishStandard) == "Samantha (Standard)")
  }

  @Test func rateAndPitchValuesAreFormatted() {
    let strings = TTSSettingsStrings(localeIdentifier: "en")
    #expect(strings.rateValue(0.5) == "50%")
    #expect(strings.rateValue(1) == "100%")
    #expect(strings.pitchValue(1.25) == "1.25×")
  }

  @Test func languageNamesComeFromTheSharedPhraseTable() {
    let portuguese = TTSSettingsStrings(localeIdentifier: "pt-BR")
    #expect(portuguese.languageName(for: .brazilianPortuguese) == "Português (Brasil)")
    #expect(portuguese.languageName(for: .english) == "Inglês")
  }

  @Test func missingPortugueseTextNamesFallback() {
    let strings = TTSSettingsStrings(localeIdentifier: "pt-BR")
    let text = strings.portugueseUnavailableText(fallbackVoiceName: "Samantha")
    #expect(text.contains("Samantha"))
    #expect(text.contains("português"))
    #expect(!strings.portugueseNoVoiceText.isEmpty)
    #expect(
      strings.portugueseNoVoiceText
        != strings.portugueseUnavailableText(fallbackVoiceName: "x"))
  }

  @Test func errorTextExistsForEveryTTSError() {
    let strings = TTSSettingsStrings(localeIdentifier: "en")
    let errors: [TTSError] = [
      .emptyText, .textTooLong(limit: 10), .invalidRate, .invalidPitch, .nothingToReplay,
      .voiceUnavailable, .synthesisFailed, .audioUnavailable,
    ]
    for error in errors {
      #expect(!strings.errorText(for: error).isEmpty)
    }
  }

  @Test func previewSamplesFollowTheSpokenLanguage() {
    let strings = TTSSettingsStrings(localeIdentifier: "en")
    #expect(strings.previewSampleText(for: .english) == "This is how the voice sounds.")
    #expect(strings.previewSampleText(for: .brazilianPortuguese) == "É assim que a voz soa.")
  }

  @Test func accessibilityIdentifiersAreUniqueAndPrefixed() {
    let identifiers = TTSSettingsAccessibilityID.all
    #expect(Set(identifiers).count == identifiers.count)
    #expect(identifiers.allSatisfy { $0.hasPrefix("settings-tts-") })
  }
}
