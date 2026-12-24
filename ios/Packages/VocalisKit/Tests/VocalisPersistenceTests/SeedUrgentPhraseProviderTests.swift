import Testing
import VocalisContracts

@testable import VocalisPersistence

@Suite("SeedUrgentPhraseProvider")
struct SeedUrgentPhraseProviderTests {
  @Test func englishStartsWithTheSixBoardPhrases() async throws {
    let phrases = try await SeedUrgentPhraseProvider().urgentPhrases(language: .english)
    #expect(
      phrases.prefix(6).map(\.text) == [
        "I need help now.", "I am in pain.", "I cannot speak. Please wait while I type.",
        "I cannot breathe well.", "Please stop.", "Please call my family.",
      ])
  }

  @Test(arguments: LanguageTag.mvpLanguages)
  func everyCatalogPhraseIsServedOnce(language: LanguageTag) async throws {
    let phrases = try await SeedUrgentPhraseProvider().urgentPhrases(language: language)
    let catalog = UrgentSeedCatalog.current.phrases(for: language)
    #expect(phrases.count == catalog.count)
    #expect(Set(phrases.map(\.id)) == Set(catalog.map(\.id)))
    #expect(phrases.allSatisfy { $0.language == language })
  }

  @Test func bothLanguagesFollowTheSameIntentOrder() async throws {
    let provider = SeedUrgentPhraseProvider()
    let english = try await provider.urgentPhrases(language: .english)
    let portuguese = try await provider.urgentPhrases(language: .brazilianPortuguese)
    let catalog = UrgentSeedCatalog.current
    let positions = { (phrases: [UrgentPhrase], language: LanguageTag) in
      phrases.map { phrase in
        catalog.phrases(for: language).firstIndex { $0.id == phrase.id }
      }
    }
    #expect(positions(english, .english) == positions(portuguese, .brazilianPortuguese))
  }
}
