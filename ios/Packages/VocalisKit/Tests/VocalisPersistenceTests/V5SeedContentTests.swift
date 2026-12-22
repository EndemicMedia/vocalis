import Foundation
import Testing
import VocalisContracts

@testable import VocalisPersistence

@Suite("V5 seed content")
struct V5SeedContentTests {
  private static let catalogs = [UrgentSeedCatalog.current, EverydaySeedCatalog.current]

  @Test("English and pt-BR are paired in alternating order")
  func languagesArePaired() {
    for catalog in Self.catalogs {
      #expect(!catalog.phrases.isEmpty)
      #expect(catalog.phrases.count.isMultiple(of: 2))
      for (index, phrase) in catalog.phrases.enumerated() {
        #expect(phrase.language == LanguageTag.mvpLanguages[index % 2])
      }
    }
  }

  @Test("IDs and texts are unique across all catalogs, and content is valid")
  func contentIsUniqueAndValid() throws {
    let phrases = ([SeedCatalog.current] + Self.catalogs).flatMap(\.phrases)

    #expect(Set(phrases.map(\.id)).count == phrases.count)
    #expect(Set(phrases.map { "\($0.language)|\($0.text)" }).count == phrases.count)
    for phrase in phrases {
      try phrase.content.validate()
    }
  }

  @Test("pt-BR stays marked as awaiting native review (H3)")
  func portugueseAwaitsReview() {
    #expect(UrgentSeedCatalog.needsNativeReview == [.brazilianPortuguese])
    #expect(EverydaySeedCatalog.needsNativeReview == [.brazilianPortuguese])
  }
}
