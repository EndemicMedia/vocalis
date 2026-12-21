import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("TTSVoiceCatalog contract and fake")
struct TTSVoiceCatalogContractTests {
  private static let englishPremium = TTSVoice(
    identifier: "com.test.en.premium",
    name: "Samantha Premium",
    language: .english,
    quality: .premium
  )

  private static let englishEnhanced = TTSVoice(
    identifier: "com.test.en.enhanced",
    name: "Samantha Enhanced",
    language: .english,
    quality: .enhanced
  )

  private static let englishStandardA = TTSVoice(
    identifier: "com.test.en.standard.a",
    name: "Alex",
    language: .english,
    quality: .standard
  )

  private static let englishStandardB = TTSVoice(
    identifier: "com.test.en.standard.b",
    name: "Daniel",
    language: .english,
    quality: .standard
  )

  private static let portuguesePremium = TTSVoice(
    identifier: "com.test.pt.premium",
    name: "Luciana Premium",
    language: .brazilianPortuguese,
    quality: .premium
  )

  private static let portugueseStandard = TTSVoice(
    identifier: "com.test.pt.standard",
    name: "Luciana",
    language: .brazilianPortuguese,
    quality: .standard
  )

  @Test func availableVoicesDeduplicatesAndSortsDeterministically() async {
    let duplicate = TTSVoice(
      identifier: Self.englishPremium.identifier,
      name: "Duplicate",
      language: .brazilianPortuguese,
      quality: .standard
    )
    let catalog = FakeTTSVoiceCatalog(voices: [
      Self.portugueseStandard,
      Self.englishStandardB,
      Self.englishPremium,
      duplicate,
      Self.englishEnhanced,
      Self.englishStandardA,
    ])

    let voices = await catalog.availableVoices()

    #expect(
      voices == [
        Self.englishPremium,
        Self.englishEnhanced,
        Self.englishStandardA,
        Self.englishStandardB,
        Self.portugueseStandard,
      ])
    #expect(voices.filter { $0.identifier == Self.englishPremium.identifier }.count == 1)
    #expect(voices.first?.name == Self.englishPremium.name)
  }

  @Test func availabilityPrefersMatchingInstalledVoiceThenBestMatching() async {
    let catalog = FakeTTSVoiceCatalog(voices: [
      Self.portugueseStandard,
      Self.englishPremium,
      Self.portuguesePremium,
    ])

    let best = await catalog.availability(for: .brazilianPortuguese)
    #expect(best == .available(voice: Self.portuguesePremium))
    #expect(best.isAvailable)
    #expect(best.language == .brazilianPortuguese)
    #expect(best.voice == Self.portuguesePremium)
    #expect(best.fallbackVoice == nil)

    let preferred = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: Self.portugueseStandard.identifier
    )
    #expect(preferred == .available(voice: Self.portugueseStandard))

    let wrongLanguage = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: Self.englishPremium.identifier
    )
    #expect(wrongLanguage == .available(voice: Self.portuguesePremium))

    let missingIdentifier = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: "com.test.pt.missing"
    )
    #expect(missingIdentifier == .available(voice: Self.portuguesePremium))
  }

  @Test func missingLanguageReturnsDeterministicFallbackAndExplicitPreference() async throws {
    let spanish = try #require(LanguageTag(rawValue: "es"))
    let catalog = FakeTTSVoiceCatalog(voices: [
      Self.englishStandardA,
      Self.portugueseStandard,
      Self.englishPremium,
    ])

    let noPreference = await catalog.availability(for: spanish)
    #expect(noPreference == .unavailable(language: spanish, fallback: Self.englishPremium))
    #expect(!noPreference.isAvailable)
    #expect(noPreference.language == spanish)
    #expect(noPreference.voice == Self.englishPremium)
    #expect(noPreference.fallbackVoice == Self.englishPremium)

    let preferredOtherLanguage = await catalog.availability(
      for: spanish,
      preferredIdentifier: Self.portugueseStandard.identifier
    )
    #expect(
      preferredOtherLanguage
        == .unavailable(language: spanish, fallback: Self.portugueseStandard))

    let preferredMissing = await catalog.availability(
      for: spanish,
      preferredIdentifier: "com.test.es.missing"
    )
    #expect(preferredMissing == .unavailable(language: spanish, fallback: Self.englishPremium))
  }

  @Test func emptyCatalogReportsNoVoiceFallback() async {
    let catalog = FakeTTSVoiceCatalog()

    #expect(await catalog.availableVoices().isEmpty)
    let result = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: Self.portuguesePremium.identifier
    )
    #expect(result == .unavailable(language: .brazilianPortuguese, fallback: nil))
    #expect(!result.isAvailable)
    #expect(result.language == .brazilianPortuguese)
    #expect(result.voice == nil)
    #expect(result.fallbackVoice == nil)
  }

  @Test func helperMethodsFilterAndLookUpInstalledVoices() async throws {
    let french = try #require(LanguageTag(rawValue: "fr"))
    let catalog = FakeTTSVoiceCatalog(voices: [
      Self.portugueseStandard,
      Self.englishStandardA,
      Self.englishPremium,
    ])

    let english = await catalog.availability(for: .english)
    #expect(english == .available(voice: Self.englishPremium))
    #expect(
      await catalog.voice(withIdentifier: Self.englishStandardA.identifier)
        == Self.englishStandardA)
    #expect(await catalog.voice(withIdentifier: "com.test.missing") == nil)
    #expect(await catalog.voices(for: .english) == [Self.englishPremium, Self.englishStandardA])
    #expect(await catalog.voices(for: .brazilianPortuguese) == [Self.portugueseStandard])
    #expect(await catalog.voices(for: french).isEmpty)
  }

  @Test func voiceQualityAndIdentityValuesAreFrozen() {
    #expect(TTSVoiceQuality.standard.rawValue == 1)
    #expect(TTSVoiceQuality.enhanced.rawValue == 2)
    #expect(TTSVoiceQuality.premium.rawValue == 3)
    #expect(TTSVoiceQuality.allCases == [.standard, .enhanced, .premium])
    #expect(TTSVoiceQuality.standard < .enhanced)
    #expect(TTSVoiceQuality.enhanced < .premium)
    #expect(
      [TTSVoiceQuality.premium, .standard, .enhanced].sorted() == [
        .standard, .enhanced, .premium,
      ])
    #expect(Self.englishPremium.id == Self.englishPremium.identifier)
    #expect(Self.englishPremium.quality == .premium)
    #expect(Self.englishPremium.language == .english)
  }
}
