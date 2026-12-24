import Foundation
import VocalisContracts

/// The live ``UrgentPhraseProvider``: the curated ``UrgentSeedCatalog``, with
/// no model, no network and no store.
///
/// Order is curation. The Urgent board shows the first six
/// (`20-ui-specification.md`, section 6.3), so the ones that must always be
/// there come first: help, pain, cannot speak, breathing, stop, family. The
/// rest of the catalog follows in catalog order.
public struct SeedUrgentPhraseProvider: UrgentPhraseProvider {
  public var origin: ServiceOrigin { .live }

  /// Seed numbers of the first six, per language (odd is English, the next
  /// even number is the same intent in Brazilian Portuguese).
  private static let firstIntents = [1001, 1003, 1019, 1005, 1013, 1011]

  private let catalog: SeedCatalog

  public init(catalog: SeedCatalog = UrgentSeedCatalog.current) {
    self.catalog = catalog
  }

  public func urgentPhrases(language: LanguageTag) async throws(RepositoryError)
    -> [UrgentPhrase]
  {
    let phrases = catalog.phrases(for: language)
    let firstIDs = Self.firstIntents.map {
      SeedPhraseID.make(language == .brazilianPortuguese ? $0 + 1 : $0)
    }
    let first = firstIDs.compactMap { id in phrases.first { $0.id == id } }
    let rest = phrases.filter { !firstIDs.contains($0.id) }
    return (first + rest).map {
      UrgentPhrase(id: $0.id, text: $0.text, language: $0.language)
    }
  }
}
