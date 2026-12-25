#if DEBUG
  import Foundation
  import VocalisContracts

  /// Seeding spec behind ``LocalDataFixtures/seedPhraseSpecs``.
  ///
  /// A spec is what a seed runner installs: content plus the favorite flag.
  /// The repository assigns IDs and timestamps on install, so specs carry
  /// neither. The JSON mirror in `TestFixtures/local-data/seed-phrases.json`
  /// is checked field by field against these specs.
  public struct SeedPhraseSpec: Hashable, Sendable, Codable {
    /// Phrase text, as authored.
    public var text: String

    /// Language of ``text``.
    public var language: LanguageTag

    /// Free-form tags in display order.
    public var tags: [String]

    /// Whether the seeded phrase starts as a favorite.
    public var isFavorite: Bool

    /// Creates a spec.
    public init(text: String, language: LanguageTag, tags: [String] = [], isFavorite: Bool = false)
    {
      self.text = text
      self.language = language
      self.tags = tags
      self.isFavorite = isFavorite
    }

    /// The editable content a seed runner passes to the repository.
    public var content: PhraseContent {
      PhraseContent(text: text, language: language, tags: tags)
    }
  }

  extension LocalDataFixtures {
    /// The V2-T05 starter bank as specs: 24 phrases in catalog order, 12 per
    /// MVP language, 4 favorites (2 per language).
    ///
    /// Mirrors `SeedCatalog.current` (catalog version 1) exactly. Test support
    /// cannot import `VocalisPersistence`, so this is a copy: the counts are
    /// tied to `TestFixtures/seed/expected-seed-counts.json` by an L1 test and
    /// to the real catalog by a hosted test (`SeedFixtureSyncTests`). Update
    /// all three together when the catalog grows.
    public static let seedPhraseSpecs: [SeedPhraseSpec] = [
      SeedPhraseSpec(text: "Hello, how are you?", language: .english, tags: ["greeting"]),
      SeedPhraseSpec(text: "Olá, tudo bem?", language: .brazilianPortuguese, tags: ["saudação"]),
      SeedPhraseSpec(
        text: "Good morning!", language: .english, tags: ["greeting"], isFavorite: true),
      SeedPhraseSpec(
        text: "Bom dia!", language: .brazilianPortuguese, tags: ["saudação"], isFavorite: true),
      SeedPhraseSpec(text: "Thank you so much.", language: .english, tags: ["polite"]),
      SeedPhraseSpec(
        text: "Muito obrigado pela ajuda.", language: .brazilianPortuguese, tags: ["educado"]),
      SeedPhraseSpec(
        text: "Could you repeat that, please?", language: .english, tags: ["conversation"]),
      SeedPhraseSpec(
        text: "Você pode repetir, por favor?", language: .brazilianPortuguese, tags: ["conversa"]),
      SeedPhraseSpec(text: "Please speak more slowly.", language: .english, tags: ["conversation"]),
      SeedPhraseSpec(
        text: "Por favor, fale mais devagar.", language: .brazilianPortuguese, tags: ["conversa"]),
      SeedPhraseSpec(text: "I need a moment, please.", language: .english, tags: ["needs"]),
      SeedPhraseSpec(
        text: "Preciso de um momento, por favor.", language: .brazilianPortuguese,
        tags: ["necessidades"]),
      SeedPhraseSpec(text: "Can you help me?", language: .english, tags: ["needs"]),
      SeedPhraseSpec(
        text: "Pode me ajudar?", language: .brazilianPortuguese, tags: ["necessidades"]),
      SeedPhraseSpec(text: "I would like a glass of water.", language: .english, tags: ["needs"]),
      SeedPhraseSpec(
        text: "Eu gostaria de um copo de água.", language: .brazilianPortuguese,
        tags: ["necessidades"]),
      SeedPhraseSpec(text: "Where is the restroom?", language: .english, tags: ["travel"]),
      SeedPhraseSpec(
        text: "Onde fica o banheiro?", language: .brazilianPortuguese, tags: ["viagem"]),
      SeedPhraseSpec(text: "How much does this cost?", language: .english, tags: ["travel"]),
      SeedPhraseSpec(text: "Quanto custa isto?", language: .brazilianPortuguese, tags: ["viagem"]),
      SeedPhraseSpec(
        text: "I am feeling well today.", language: .english, tags: ["feelings"],
        isFavorite: true),
      SeedPhraseSpec(
        text: "Estou me sentindo bem hoje.", language: .brazilianPortuguese,
        tags: ["sentimentos"], isFavorite: true),
      SeedPhraseSpec(text: "Let's take a break.", language: .english, tags: ["work"]),
      SeedPhraseSpec(
        text: "Vamos fazer uma pausa.", language: .brazilianPortuguese, tags: ["trabalho"]),
    ]

    /// Number of seed specs per MVP language (en and pt-BR).
    public static var seedSpecCountPerLanguage: [LanguageTag: Int] {
      Dictionary(grouping: seedPhraseSpecs, by: \.language).mapValues(\.count)
    }

    /// History drafts a test can append in one call-site each. Texts are
    /// starter style, never real user data.
    public static let historyDrafts: [HistoryDraft] = [
      HistoryDraft(text: "Hello!", language: .english, source: .text),
      HistoryDraft(
        text: "Você pode repetir, por favor?", language: .brazilianPortuguese, source: .speech),
      HistoryDraft(text: "Água, por favor.", language: .brazilianPortuguese, source: .phraseBank),
    ]

    /// Four recorded entries, fixture IDs 101 to 104, `createdAt` ascending
    /// from ``referenceDate`` by 10 seconds each. List order is the reverse.
    public static let historyEntries: [HistoryEntry] = [
      historyFixture(101, "Hello!", .english, .text, offset: 0),
      historyFixture(
        102, "Você pode repetir, por favor?", .brazilianPortuguese, .speech, offset: 10),
      historyFixture(103, "Água, por favor.", .brazilianPortuguese, .phraseBank, offset: 20),
      historyFixture(104, "Thank you.", .english, .text, offset: 30),
    ]

    private static func historyFixture(
      _ index: UInt64,
      _ text: String,
      _ language: LanguageTag,
      _ source: UtteranceSource,
      offset: TimeInterval
    ) -> HistoryEntry {
      HistoryEntry(
        id: fixtureID(index),
        text: text,
        language: language,
        source: source,
        createdAt: referenceDate.addingTimeInterval(offset)
      )
    }

    /// Fresh-install settings with history off and no display name.
    public static let historyDisabledSettings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: nil, primaryLanguage: .english)
    )

    /// Settings with a pt-BR primary language, a display name, history on.
    public static let portugueseSettings = AppSettings(
      isHistoryEnabled: true,
      profile: ProfileBasics(displayName: "Ana", primaryLanguage: .brazilianPortuguese)
    )

    /// Settings with history off, a display name and pt-BR primary language.
    public static let disabledPortugueseSettings = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: "Ana", primaryLanguage: .brazilianPortuguese)
    )

    /// Profile basics used by settings and migration fixtures.
    public static let namedProfile = ProfileBasics(
      displayName: "Ana",
      primaryLanguage: .brazilianPortuguese
    )

    /// Text exactly at ``ContentLimits/maximumTextLength``.
    public static var textAtLimit: String {
      String(repeating: "a", count: ContentLimits.maximumTextLength)
    }

    /// Text one character over ``ContentLimits/maximumTextLength``.
    public static var textOverLimit: String {
      String(repeating: "a", count: ContentLimits.maximumTextLength + 1)
    }

    /// Deterministic phrase content numbered from 1: `"Fixture phrase <n>"`
    /// in `language`, one `fixture` tag. Same `index` gives the same value
    /// on every run and machine.
    public static func fixturePhraseContent(index: Int, language: LanguageTag = .english)
      -> PhraseContent
    {
      PhraseContent(text: "Fixture phrase \(index)", language: language, tags: ["fixture"])
    }

    /// `count` deterministic contents numbered from 1.
    public static func fixturePhraseContents(count: Int, language: LanguageTag = .english)
      -> [PhraseContent]
    {
      guard count > 0 else {
        return []
      }
      return (1...count).map { fixturePhraseContent(index: $0, language: language) }
    }

    /// Deterministic history entry numbered by `index`, timestamps ascending
    /// from ``referenceDate`` by `index` seconds.
    public static func fixtureHistoryEntry(index: UInt64) -> HistoryEntry {
      HistoryEntry(
        id: fixtureID(200 + index),
        text: "Fixture utterance \(index)",
        language: .english,
        source: .text,
        createdAt: referenceDate.addingTimeInterval(TimeInterval(index))
      )
    }
  }
#endif
