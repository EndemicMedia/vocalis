import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisTTS

#if canImport(AVFoundation)
  import AVFoundation
#endif

@Suite("System voice catalog")
struct SystemVoiceCatalogTests {
  private struct StubVoiceProvider: SystemVoiceProviding {
    var voices: [TTSVoice]

    func installedVoices() -> [TTSVoice] {
      voices
    }
  }

  private static let duplicateEnglishPremium = TTSVoice(
    identifier: TTSFixtures.englishPremium.identifier,
    name: "Duplicate",
    language: .brazilianPortuguese,
    quality: .standard
  )

  private static let unsortedWithDuplicate: [TTSVoice] = [
    TTSFixtures.portugueseStandard,
    TTSFixtures.englishStandard,
    TTSFixtures.englishPremium,
    duplicateEnglishPremium,
    TTSFixtures.englishEnhanced,
  ]

  @Test func availableVoicesFollowFrozenDeterministicOrder() async {
    let catalog: any TTSVoiceCatalog = SystemVoiceCatalog(
      provider: StubVoiceProvider(voices: Self.unsortedWithDuplicate)
    )
    #expect(catalog.origin == .live)

    let voices = await catalog.availableVoices()

    #expect(
      voices == [
        TTSFixtures.englishPremium,
        TTSFixtures.englishEnhanced,
        TTSFixtures.englishStandard,
        TTSFixtures.portugueseStandard,
      ])
    #expect(voices.count == Set(voices.map(\.identifier)).count)
    #expect(voices.first?.name == TTSFixtures.englishPremium.name)
    #expect(await catalog.availableVoices() == voices)
  }

  @Test func systemCatalogMatchesFrozenFakeOrderingAndSelection() async {
    let fixtures: [[TTSVoice]] = [
      TTSFixtures.allVoices,
      TTSFixtures.englishOnlyVoices,
      TTSFixtures.portugueseOnlyVoices,
      TTSFixtures.emptyVoices,
      Self.unsortedWithDuplicate,
    ]
    let preferredIdentifiers: [String?] = [
      nil,
      TTSFixtures.englishPremium.identifier,
      TTSFixtures.portugueseStandard.identifier,
      "com.test.tts.missing",
    ]

    for voices in fixtures {
      let system = SystemVoiceCatalog(provider: StubVoiceProvider(voices: voices))
      let fake = FakeTTSVoiceCatalog(voices: voices)
      #expect(await system.availableVoices() == (await fake.availableVoices()))
      for language in LanguageTag.mvpLanguages {
        for preferred in preferredIdentifiers {
          #expect(
            await system.availability(for: language, preferredIdentifier: preferred)
              == (await fake.availability(for: language, preferredIdentifier: preferred)))
        }
      }
    }
  }

  @Test func portugueseAvailabilityReportsInstalledVoiceAndHonorsPreference() async {
    let catalog = TTSFixtures.makeAllVoicesCatalog()
    let system = SystemVoiceCatalog(provider: StubVoiceProvider(voices: TTSFixtures.allVoices))

    let best = await system.brazilianPortugueseAvailability()
    #expect(best == .available(voice: TTSFixtures.portuguesePremium))
    #expect(best.isAvailable)
    #expect(best.language == .brazilianPortuguese)
    #expect(best.voice == TTSFixtures.portuguesePremium)
    #expect(best.fallbackVoice == nil)

    let preferred = await system.brazilianPortugueseAvailability(
      preferredIdentifier: TTSFixtures.portugueseStandard.identifier
    )
    #expect(preferred == .available(voice: TTSFixtures.portugueseStandard))

    let wrongLanguage = await system.brazilianPortugueseAvailability(
      preferredIdentifier: TTSFixtures.englishPremium.identifier
    )
    #expect(wrongLanguage == .available(voice: TTSFixtures.portuguesePremium))

    #expect(await catalog.availability(for: .brazilianPortuguese) == best)
  }

  @Test func missingPortugueseReportsTypedUnavailableWithFallback() async {
    let system = SystemVoiceCatalog(
      provider: StubVoiceProvider(voices: TTSFixtures.englishOnlyVoices)
    )
    let fake = TTSFixtures.makeMissingPortugueseCatalog()

    let result = await system.brazilianPortugueseAvailability()

    #expect(
      result == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishPremium))
    #expect(!result.isAvailable)
    #expect(result.language == .brazilianPortuguese)
    #expect(result.voice == TTSFixtures.englishPremium)
    #expect(result.fallbackVoice == TTSFixtures.englishPremium)
    #expect(await fake.availability(for: .brazilianPortuguese) == result)
  }

  @Test func preferredInstalledVoiceBecomesFallbackWhenLanguageMissing() async {
    let system = SystemVoiceCatalog(
      provider: StubVoiceProvider(voices: TTSFixtures.englishOnlyVoices)
    )

    let preferredOtherLanguage = await system.brazilianPortugueseAvailability(
      preferredIdentifier: TTSFixtures.englishStandard.identifier
    )
    #expect(
      preferredOtherLanguage
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishStandard))

    let preferredMissing = await system.brazilianPortugueseAvailability(
      preferredIdentifier: "com.test.tts.missing"
    )
    #expect(
      preferredMissing
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishPremium))
  }

  @Test func emptyVoiceListReportsNoFallback() async {
    let system = SystemVoiceCatalog(provider: StubVoiceProvider(voices: []))

    #expect(await system.availableVoices().isEmpty)
    let result = await system.brazilianPortugueseAvailability(
      preferredIdentifier: TTSFixtures.portuguesePremium.identifier
    )
    #expect(result == .unavailable(language: .brazilianPortuguese, fallback: nil))
    #expect(result.voice == nil)
    #expect(result.fallbackVoice == nil)
  }

  #if canImport(AVFoundation)
    @Test func systemQualityTiersMapToContractTiers() {
      #expect(AVSpeechSynthesisVoiceProvider.quality(for: .premium) == .premium)
      #expect(AVSpeechSynthesisVoiceProvider.quality(for: .enhanced) == .enhanced)
      #expect(AVSpeechSynthesisVoiceProvider.quality(for: .default) == .standard)
    }

    @Test func liveSystemVoiceListSatisfiesCatalogInvariants() async {
      let catalog = SystemVoiceCatalog()
      let voices = await catalog.availableVoices()

      #expect(voices.count == Set(voices.map(\.identifier)).count)
      #expect(voices == VoiceCatalogOrdering.ordered(voices))
      for voice in voices {
        #expect(!voice.identifier.isEmpty)
        #expect(!voice.name.isEmpty)
        #expect(LanguageTag(rawValue: voice.language.rawValue) == voice.language)
      }

      let availability = await catalog.brazilianPortugueseAvailability()
      let matching = voices.filter { $0.language == .brazilianPortuguese }
      if let first = matching.first {
        #expect(availability == .available(voice: first))
      } else {
        #expect(
          availability == .unavailable(language: .brazilianPortuguese, fallback: voices.first))
      }
    }
  #endif
}
