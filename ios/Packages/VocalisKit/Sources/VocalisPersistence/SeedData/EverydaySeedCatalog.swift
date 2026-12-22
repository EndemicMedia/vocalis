import Foundation
import VocalisContracts

/// Additional everyday phrases prepared for the V5-T08 phrase bank.
///
/// Not installed yet: ``SeedCatalog/current`` is unchanged until locale-aware
/// seed loading (V5-T08) appends these.
public enum EverydaySeedCatalog {
  /// Languages whose strings still await native-speaker review (human gate
  /// H3, `needs-native-review`). Remove a language only after that review.
  public static let needsNativeReview: Set<LanguageTag> = [.brazilianPortuguese]

  /// The curated phrases, English and Brazilian Portuguese paired by intent.
  public static let current = SeedCatalog(
    version: 1,
    phrases: [
      // Yes.
      SeedPhrase(
        id: SeedPhraseID.make(101),
        text: "Yes, please.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(102),
        text: "Sim, por favor.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // No.
      SeedPhrase(
        id: SeedPhraseID.make(103),
        text: "No, thank you.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(104),
        text: "Não, agradeço.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Not understood.
      SeedPhrase(
        id: SeedPhraseID.make(105),
        text: "I did not understand.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(106),
        text: "Não entendi.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Still typing.
      SeedPhrase(
        id: SeedPhraseID.make(107),
        text: "Please wait, I am still typing.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(108),
        text: "Espere, ainda estou digitando.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Hunger.
      SeedPhrase(
        id: SeedPhraseID.make(109),
        text: "I am hungry.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(110),
        text: "Estou com fome.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Thirst.
      SeedPhrase(
        id: SeedPhraseID.make(111),
        text: "I am thirsty.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(112),
        text: "Estou com sede.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Temperature.
      SeedPhrase(
        id: SeedPhraseID.make(113),
        text: "I am cold.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(114),
        text: "Estou com frio.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Rest.
      SeedPhrase(
        id: SeedPhraseID.make(115),
        text: "I want to rest.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(116),
        text: "Quero descansar.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Going home.
      SeedPhrase(
        id: SeedPhraseID.make(117),
        text: "I want to go home.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(118),
        text: "Quero ir para casa.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
      // Farewell.
      SeedPhrase(
        id: SeedPhraseID.make(119),
        text: "See you later.",
        language: .english,
        tags: ["everyday"]
      ),
      SeedPhrase(
        id: SeedPhraseID.make(120),
        text: "Até mais tarde.",
        language: .brazilianPortuguese,
        tags: ["dia a dia"]
      ),
    ]
  )
}
