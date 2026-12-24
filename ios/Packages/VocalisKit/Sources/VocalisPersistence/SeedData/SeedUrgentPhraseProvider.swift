import VocalisContracts

/// The live ``UrgentPhraseProvider``: the curated catalog, read from memory, so
/// Urgent works with no store, no model and no network.
public struct SeedUrgentPhraseProvider: UrgentPhraseProvider {
  public var origin: ServiceOrigin { .live }

  public init() {}

  public func urgentPhrases(language: LanguageTag) async throws(RepositoryError)
    -> [UrgentPhrase]
  {
    UrgentSeedCatalog.current.phrases
      .filter { $0.language == language }
      .map { UrgentPhrase(id: $0.id, text: $0.text, language: $0.language) }
  }
}
