import Foundation
import VocalisContracts

/// Curated urgent phrases (V5-T04, FR-098, NFR-055).
///
/// Static, human-curated text that needs no model. Each phrase states what the
/// user needs; none gives a diagnosis or instructions for treating anyone.
/// The `UrgentPhraseProvider` that serves them follows the V5-T01 contract
/// freeze. These are not installed into the phrase bank.
public enum UrgentSeedCatalog {
  /// Languages whose strings still await native-speaker review (human gate
  /// H3, `needs-native-review`). Remove a language only after that review.
  public static let needsNativeReview: Set<LanguageTag> = [.brazilianPortuguese]

  /// The curated phrases, English and Brazilian Portuguese paired by intent.
  public static let current = SeedCatalog(
    version: 1,
    phrases: [
      // Help.
      SeedPhrase(
        id: SeedPhraseID.make(1001),
        text: "I need help now.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1002),
        text: "Preciso de ajuda agora.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Pain.
      SeedPhrase(
        id: SeedPhraseID.make(1003),
        text: "I am in pain.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1004),
        text: "Estou com dor.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Breathing.
      SeedPhrase(
        id: SeedPhraseID.make(1005),
        text: "I cannot breathe well.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1006),
        text: "Não consigo respirar bem.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Feeling unwell.
      SeedPhrase(
        id: SeedPhraseID.make(1007),
        text: "I feel very unwell.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1008),
        text: "Estou passando muito mal.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Emergency call.
      SeedPhrase(
        id: SeedPhraseID.make(1009),
        text: "Please call emergency services.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1010),
        text: "Por favor, ligue para a emergência.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Contacting someone.
      SeedPhrase(
        id: SeedPhraseID.make(1011),
        text: "Please call my family.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1012),
        text: "Por favor, ligue para a minha família.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Stopping.
      SeedPhrase(
        id: SeedPhraseID.make(1013),
        text: "Please stop.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1014),
        text: "Pare, por favor.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Staying.
      SeedPhrase(
        id: SeedPhraseID.make(1015),
        text: "Please stay with me.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1016),
        text: "Por favor, fique comigo.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Restroom.
      SeedPhrase(
        id: SeedPhraseID.make(1017),
        text: "I need the restroom now.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1018),
        text: "Preciso ir ao banheiro agora.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
      // Communication.
      SeedPhrase(
        id: SeedPhraseID.make(1019),
        text: "I cannot speak. Please wait while I type.",
        language: .english,
        tags: ["urgent"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(1020),
        text: "Não consigo falar. Espere enquanto eu digito, por favor.",
        language: .brazilianPortuguese,
        tags: ["urgente"]
      ),
    ]
  )
}
