#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic values for the local data fakes and tests (V2-T01).
  ///
  /// IDs come from a namespace byte plus a counter, so every run produces the
  /// same IDs and fake-generated IDs never collide with fixture IDs. Dates
  /// start at ``referenceDate``. Sample text is starter-phrase style content
  /// in English and Brazilian Portuguese, never real user data.
  public enum LocalDataFixtures {
    /// Namespace byte of IDs the fake phrase repository generates (`P`).
    public static let phraseNamespace: UInt8 = 0x50

    /// Namespace byte of IDs the fake history repository generates (`H`).
    public static let historyNamespace: UInt8 = 0x48

    /// Namespace byte of undo tokens the fake phrase repository issues (`D`).
    public static let deletionNamespace: UInt8 = 0x44

    /// Namespace byte of the fixture items below (`F`).
    public static let fixtureNamespace: UInt8 = 0x46

    /// 2027-01-01T00:00:00Z. First timestamp the fakes assign.
    public static let referenceDate = Date(timeIntervalSince1970: 1_798_761_600)

    /// UUID with `namespace` as its first byte and `index` big-endian in its
    /// last eight bytes, for example `50000000-0000-0000-0000-000000000001`.
    public static func uuid(namespace: UInt8, index: UInt64) -> UUID {
      var bytes = [UInt8](repeating: 0, count: 16)
      bytes[0] = namespace
      for offset in 0..<8 {
        bytes[15 - offset] = UInt8(truncatingIfNeeded: index >> (UInt64(offset) * 8))
      }
      return UUID(
        uuid: (
          bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
          bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        )
      )
    }

    /// ID of the `index`-th phrase a ``FakePhraseRepository`` adds (from 1).
    public static func phraseID(_ index: UInt64) -> UUID {
      uuid(namespace: phraseNamespace, index: index)
    }

    /// ID of the `index`-th entry a ``FakeHistoryRepository`` records (from 1).
    public static func historyID(_ index: UInt64) -> UUID {
      uuid(namespace: historyNamespace, index: index)
    }

    /// ID of the `index`-th undo token a ``FakePhraseRepository`` issues
    /// (from 1).
    public static func deletionID(_ index: UInt64) -> UUID {
      uuid(namespace: deletionNamespace, index: index)
    }

    /// ID of the `index`-th fixture item (from 1).
    public static func fixtureID(_ index: UInt64) -> UUID {
      uuid(namespace: fixtureNamespace, index: index)
    }

    /// Fresh-install settings with English as primary language.
    public static let defaultSettings = AppSettings.defaults(primaryLanguage: .english)

    /// English sample content.
    public static let englishContent = PhraseContent(
      text: "I need a moment, please.",
      language: .english,
      tags: ["needs"]
    )

    /// Brazilian Portuguese sample content with diacritics, for search tests.
    public static let portugueseContent = PhraseContent(
      text: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      tags: ["conversa"]
    )

    /// Two seeded starter phrases per MVP language with fixture IDs 1 to 4,
    /// in list order (``referenceDate`` minus 4 to 1 seconds). The first phrase
    /// of each language is a favorite.
    public static let starterPhrases: [PhraseItem] = [
      starter(1, "Hello!", .english, tags: ["greeting"], isFavorite: true),
      starter(2, "Yes, thank you.", .english, tags: ["reply"], isFavorite: false),
      starter(3, "Olá!", .brazilianPortuguese, tags: ["saudação"], isFavorite: true),
      starter(
        4, "Água, por favor.", .brazilianPortuguese, tags: ["necessidades"], isFavorite: false),
    ]

    private static func starter(
      _ index: UInt64,
      _ text: String,
      _ language: LanguageTag,
      tags: [String],
      isFavorite: Bool
    ) -> PhraseItem {
      let date = referenceDate.addingTimeInterval(Double(index) - 5)
      return PhraseItem(
        id: fixtureID(index),
        text: text,
        language: language,
        tags: tags,
        isFavorite: isFavorite,
        source: .seeded,
        createdAt: date,
        updatedAt: date
      )
    }
  }
#endif
