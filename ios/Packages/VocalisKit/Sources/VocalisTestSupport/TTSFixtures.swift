#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic voices, utterances and phrase-speak fixtures for V3 TTS
  /// flows (V3-T10).
  ///
  /// IDs, names and texts are test values, never real user data (NFR-023).
  /// The JSON mirror in `TestFixtures/tts/tts-fixtures.json` is checked field by
  /// field against these values by `VocalisTestSupportTests`.
  ///
  /// CI test mode never uses device audio: launch with `--vocalis-test-mode`
  /// (or `UITEST_MODE=1`, see `LaunchOptions`) so the app composes only fakes
  /// from `VocalisTestSupport`, including ``FakeTTSService`` and
  /// ``FakeTTSVoiceCatalog``. Those fakes touch no synthesizer, audio session,
  /// microphone, speaker or network. `TestFixtures/tts/README.md` documents the
  /// wiring for CI.
  public enum TTSFixtures {
    // MARK: Voices

    /// English premium system-style voice.
    public static let englishPremium = TTSVoice(
      identifier: "com.test.tts.en.samantha-premium",
      name: "Samantha Premium",
      language: .english,
      quality: .premium
    )

    /// English enhanced system-style voice.
    public static let englishEnhanced = TTSVoice(
      identifier: "com.test.tts.en.samantha-enhanced",
      name: "Samantha Enhanced",
      language: .english,
      quality: .enhanced
    )

    /// English standard system-style voice.
    public static let englishStandard = TTSVoice(
      identifier: "com.test.tts.en.samantha",
      name: "Samantha",
      language: .english,
      quality: .standard
    )

    /// Brazilian Portuguese premium system-style voice.
    public static let portuguesePremium = TTSVoice(
      identifier: "com.test.tts.pt-br.luciana-premium",
      name: "Luciana Premium",
      language: .brazilianPortuguese,
      quality: .premium
    )

    /// Brazilian Portuguese standard system-style voice.
    public static let portugueseStandard = TTSVoice(
      identifier: "com.test.tts.pt-br.luciana",
      name: "Luciana",
      language: .brazilianPortuguese,
      quality: .standard
    )

    /// Every fixture voice in the catalog's deterministic order: language
    /// ascending, quality descending, identifier ascending.
    public static let allVoices: [TTSVoice] = [
      englishPremium,
      englishEnhanced,
      englishStandard,
      portuguesePremium,
      portugueseStandard,
    ]

    /// Installed voices when pt-BR is missing: English-only device fixture.
    ///
    /// Resolving `.brazilianPortuguese` against this list yields
    /// ``VoiceAvailability/unavailable(language:fallback:)`` with
    /// ``englishPremium`` as fallback.
    public static let englishOnlyVoices: [TTSVoice] = [
      englishPremium,
      englishEnhanced,
      englishStandard,
    ]

    /// Installed voices when English is missing: pt-BR-only device fixture.
    public static let portugueseOnlyVoices: [TTSVoice] = [
      portuguesePremium,
      portugueseStandard,
    ]

    /// No installed system voices; resolving any language has no fallback.
    public static let emptyVoices: [TTSVoice] = []

    /// Best installed English voice for the full fixture list.
    public static let defaultEnglishVoice = englishPremium

    /// Best installed pt-BR voice for the full fixture list.
    public static let defaultPortugueseVoice = portuguesePremium

    // MARK: Catalog factories

    /// Catalog with every English and pt-BR fixture voice.
    public static func makeAllVoicesCatalog() -> FakeTTSVoiceCatalog {
      FakeTTSVoiceCatalog(voices: allVoices)
    }

    /// Catalog with English voices only, for the missing pt-BR voice case.
    public static func makeMissingPortugueseCatalog() -> FakeTTSVoiceCatalog {
      FakeTTSVoiceCatalog(voices: englishOnlyVoices)
    }

    /// Catalog with pt-BR voices only, for the missing English voice case.
    public static func makeMissingEnglishCatalog() -> FakeTTSVoiceCatalog {
      FakeTTSVoiceCatalog(voices: portugueseOnlyVoices)
    }

    /// Catalog with no installed voices, for the no-voice case.
    public static func makeEmptyCatalog() -> FakeTTSVoiceCatalog {
      FakeTTSVoiceCatalog(voices: emptyVoices)
    }

    // MARK: Rate and pitch

    /// Slow speech rate used by flow fixtures.
    public static let slowRate = 0.25

    /// Fast speech rate used by flow fixtures.
    public static let fastRate = 0.75

    /// Low pitch multiplier used by flow fixtures.
    public static let lowPitch = 0.75

    /// High pitch multiplier used by flow fixtures.
    public static let highPitch = 1.5

    // MARK: Utterances

    /// English starter phrase used by TTS flow tests.
    public static let englishPhrase = "Hello, how are you?"

    /// Brazilian Portuguese starter phrase used by TTS flow tests.
    public static let portuguesePhrase = "Olá, tudo bem?"

    /// English default-rate/default-pitch utterance with an explicit voice.
    public static let englishUtterance = TTSUtterance(
      text: englishPhrase,
      language: .english,
      voice: englishPremium,
      rate: TTSUtterance.normalRate,
      pitch: TTSUtterance.normalPitch
    )

    /// pt-BR default-rate/default-pitch utterance with an explicit voice.
    public static let portugueseUtterance = TTSUtterance(
      text: portuguesePhrase,
      language: .brazilianPortuguese,
      voice: portuguesePremium,
      rate: TTSUtterance.normalRate,
      pitch: TTSUtterance.normalPitch
    )

    /// English slow-rate/low-pitch utterance.
    public static let englishSlowLowPitchUtterance = TTSUtterance(
      text: "Please speak more slowly.",
      language: .english,
      voice: englishEnhanced,
      rate: slowRate,
      pitch: lowPitch
    )

    /// pt-BR fast-rate/high-pitch utterance.
    public static let portugueseFastHighPitchUtterance = TTSUtterance(
      text: "Por favor, fale mais devagar.",
      language: .brazilianPortuguese,
      voice: portugueseStandard,
      rate: fastRate,
      pitch: highPitch
    )

    /// Every flow utterance fixture, in declaration order.
    public static let allUtterances: [TTSUtterance] = [
      englishUtterance,
      portugueseUtterance,
      englishSlowLowPitchUtterance,
      portugueseFastHighPitchUtterance,
    ]

    // MARK: Phrase-speak history seed

    /// History drafts a direct phrase-bank speak records for the fixture
    /// phrases, with deterministic spoken-at times from
    /// ``LocalDataFixtures/referenceDate``.
    public static let phraseSpeakHistoryDrafts: [HistoryDraft] = [
      HistoryDraft(
        text: englishPhrase,
        language: .english,
        source: .phraseBank,
        spokenAt: LocalDataFixtures.referenceDate
      ),
      HistoryDraft(
        text: portuguesePhrase,
        language: .brazilianPortuguese,
        source: .phraseBank,
        spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(1)
      ),
    ]
  }
#endif
