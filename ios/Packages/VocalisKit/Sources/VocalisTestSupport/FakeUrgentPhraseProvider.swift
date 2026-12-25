#if DEBUG
  import Foundation
  import VocalisContracts

  /// Fake ``UrgentPhraseProvider`` with a small static en and pt-BR set. Test
  /// data only; the curated production seed belongs to V5-T04.
  public struct FakeUrgentPhraseProvider: UrgentPhraseProvider {
    public var origin: ServiceOrigin { .fake }

    public static let phrases: [UrgentPhrase] =
      make(
        ["I need help.", "Please wait.", "Please stop."], language: .english, group: 1)
      + make(
        ["Preciso de ajuda.", "Espere, por favor.", "Pare, por favor."],
        language: .brazilianPortuguese, group: 2)

    public init() {}

    public func urgentPhrases(language: LanguageTag) async throws(RepositoryError)
      -> [UrgentPhrase]
    {
      Self.phrases.filter { $0.language == language }
    }

    private static func make(_ texts: [String], language: LanguageTag, group: Int)
      -> [UrgentPhrase]
    {
      texts.enumerated().compactMap { index, text in
        UUID(uuidString: "0E6E0000-0000-4000-800\(group)-00000000000\(index + 1)")
          .map { UrgentPhrase(id: $0, text: text, language: language) }
      }
    }
  }
#endif
