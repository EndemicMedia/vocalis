import Foundation
import VocalisContracts

/// Stable identities of the curated starter phrases (V2-T05).
///
/// IDs come from a number, not from the phrase text or its position, so
/// rewording or reordering the catalog never changes them. The bytes start
/// with `5EED`, so seeded rows are recognizable in a store dump. Assign each
/// number once and never reuse it: the seed runner records installed IDs and
/// must not mistake a new phrase for an old one.
public enum SeedPhraseID {
  /// The deterministic ID for `number`, for example
  /// `5eed0000-4000-4000-8000-000000000001`.
  public static func make(_ number: Int) -> UUID {
    precondition((0...0xFFFF).contains(number), "seed ID number must fit 16 bits: \(number)")
    let low = UInt8(truncatingIfNeeded: number)
    let high = UInt8(truncatingIfNeeded: number >> 8)
    return UUID(
      uuid: (
        0x5E, 0xED, 0x00, 0x00,
        0x40, 0x00,
        0x40, 0x00,
        0x80, 0x00,
        0x00, 0x00, 0x00, 0x00,
        high, low
      )
    )
  }
}

/// One curated starter phrase of the seed bank (V2-T05).
///
/// ``id`` is stable across launches and catalog versions, so the seed runner
/// recognizes a phrase the user edited or deleted and never overwrites or
/// re-adds it. First launch stores every seed with source
/// ``PhraseSource/seeded``.
public struct SeedPhrase: Hashable, Sendable, Codable {
  /// Stable identity, from ``SeedPhraseID/make(_:)``.
  public let id: UUID

  /// Phrase text, exactly as seeded (FR-099).
  public let text: String

  /// Language of ``text``: English or Brazilian Portuguese.
  public let language: LanguageTag

  /// Tags in display order. Search matches them like the text.
  public let tags: [String]

  /// Whether the phrase starts in the favorites section (FR-048).
  public let isFavorite: Bool

  /// Creates a seed phrase.
  public init(
    id: UUID,
    text: String,
    language: LanguageTag,
    tags: [String] = [],
    isFavorite: Bool = false
  ) {
    self.id = id
    self.text = text
    self.language = language
    self.tags = tags
    self.isFavorite = isFavorite
  }

  /// The editable content of this seed, validated like any user content.
  public var content: PhraseContent {
    PhraseContent(text: text, language: language, tags: tags)
  }
}

/// The curated starter phrase bank installed on first launch (V2-T05).
///
/// English and Brazilian Portuguese are first-class: every phrase carries its
/// ``LanguageTag``, the two languages alternate in curated order, and both get
/// the same treatment (ADR-010). ``version`` increases when phrases are
/// appended; the seed runner records it and only adds phrases the recorded
/// state does not know yet, so a newer catalog never touches existing rows.
///
/// The catalog is `Codable` so it can move to a JSON bundle unchanged once
/// the package target declares resources. Today it is Swift data because
/// `Package.swift` is A0-owned and declares none for `VocalisPersistence`.
public struct SeedCatalog: Hashable, Sendable, Codable {
  /// Catalog generation. Increment when adding phrases; never reuse one.
  public let version: Int

  /// Every starter phrase, in curated display order.
  public let phrases: [SeedPhrase]

  /// Creates a catalog. Session tests use small custom catalogs; the app
  /// installs ``current``.
  public init(version: Int, phrases: [SeedPhrase]) {
    self.version = version
    self.phrases = phrases
  }

  /// 2026-01-01T00:00:00Z, the first seed timestamp.
  ///
  /// Fixed so ordering and tests are deterministic: seeds get one second per
  /// position, and phrases the user adds later sort after the bank.
  public static let referenceDate = Date(timeIntervalSince1970: 1_767_225_600)

  /// Version 1: 12 English and 12 Brazilian Portuguese phrases, 4 favorites,
  /// paired by intent so both languages appear from the first screen.
  public static let current = SeedCatalog(
    version: 1,
    phrases: [
      // Greeting.
      SeedPhrase(
        id: SeedPhraseID.make(1),
        text: "Hello, how are you?",
        language: .english,
        tags: ["greeting"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(2),
        text: "Olá, tudo bem?",
        language: .brazilianPortuguese,
        tags: ["saudação"]
      ),
      // Greeting, favorite.
      SeedPhrase(
        id: SeedPhraseID.make(3),
        text: "Good morning!",
        language: .english,
        tags: ["greeting"],
        isFavorite: true
      ),
      SeedPhrase(
        id: SeedPhraseID.make(4),
        text: "Bom dia!",
        language: .brazilianPortuguese,
        tags: ["saudação"],
        isFavorite: true
      ),
      // Thanks.
      SeedPhrase(
        id: SeedPhraseID.make(5),
        text: "Thank you so much.",
        language: .english,
        tags: ["polite"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(6),
        text: "Muito obrigado pela ajuda.",
        language: .brazilianPortuguese,
        tags: ["educado"]
      ),
      // Asking to repeat.
      SeedPhrase(
        id: SeedPhraseID.make(7),
        text: "Could you repeat that, please?",
        language: .english,
        tags: ["conversation"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(8),
        text: "Você pode repetir, por favor?",
        language: .brazilianPortuguese,
        tags: ["conversa"]
      ),
      // Asking for slower speech.
      SeedPhrase(
        id: SeedPhraseID.make(9),
        text: "Please speak more slowly.",
        language: .english,
        tags: ["conversation"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(10),
        text: "Por favor, fale mais devagar.",
        language: .brazilianPortuguese,
        tags: ["conversa"]
      ),
      // Needing a moment.
      SeedPhrase(
        id: SeedPhraseID.make(11),
        text: "I need a moment, please.",
        language: .english,
        tags: ["needs"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(12),
        text: "Preciso de um momento, por favor.",
        language: .brazilianPortuguese,
        tags: ["necessidades"]
      ),
      // Asking for help.
      SeedPhrase(
        id: SeedPhraseID.make(13),
        text: "Can you help me?",
        language: .english,
        tags: ["needs"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(14),
        text: "Pode me ajudar?",
        language: .brazilianPortuguese,
        tags: ["necessidades"]
      ),
      // Asking for water.
      SeedPhrase(
        id: SeedPhraseID.make(15),
        text: "I would like a glass of water.",
        language: .english,
        tags: ["needs"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(16),
        text: "Eu gostaria de um copo de água.",
        language: .brazilianPortuguese,
        tags: ["necessidades"]
      ),
      // Finding the restroom.
      SeedPhrase(
        id: SeedPhraseID.make(17),
        text: "Where is the restroom?",
        language: .english,
        tags: ["travel"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(18),
        text: "Onde fica o banheiro?",
        language: .brazilianPortuguese,
        tags: ["viagem"]
      ),
      // Asking a price.
      SeedPhrase(
        id: SeedPhraseID.make(19),
        text: "How much does this cost?",
        language: .english,
        tags: ["travel"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(20),
        text: "Quanto custa isto?",
        language: .brazilianPortuguese,
        tags: ["viagem"]
      ),
      // Feeling well, favorite.
      SeedPhrase(
        id: SeedPhraseID.make(21),
        text: "I am feeling well today.",
        language: .english,
        tags: ["feelings"],
        isFavorite: true
      ),
      SeedPhrase(
        id: SeedPhraseID.make(22),
        text: "Estou me sentindo bem hoje.",
        language: .brazilianPortuguese,
        tags: ["sentimentos"],
        isFavorite: true
      ),
      // Taking a break.
      SeedPhrase(
        id: SeedPhraseID.make(23),
        text: "Let's take a break.",
        language: .english,
        tags: ["work"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(24),
        text: "Vamos fazer uma pausa.",
        language: .brazilianPortuguese,
        tags: ["trabalho"]
      ),
    ]
  )

  /// IDs of every phrase in this catalog.
  public var ids: Set<UUID> {
    Set(phrases.map(\.id))
  }

  /// Phrases in `language`, in catalog order.
  public func phrases(for language: LanguageTag) -> [SeedPhrase] {
    phrases.filter { $0.language == language }
  }

  /// Phrases that start as favorites (FR-048).
  public var favorites: [SeedPhrase] {
    phrases.filter(\.isFavorite)
  }

  /// Creation time of the phrase at `index`: ``referenceDate`` plus one
  /// second per position, so the bank keeps its curated list order.
  public func createdAt(at index: Int) -> Date {
    Self.referenceDate.addingTimeInterval(TimeInterval(index))
  }
}
