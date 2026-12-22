import Foundation

/// One curated urgent phrase. Static, human-written text; never generated.
public struct UrgentPhrase: Identifiable, Hashable, Sendable, Codable {
  public let id: UUID
  public let text: String
  public let language: LanguageTag

  public init(id: UUID, text: String, language: LanguageTag) {
    self.id = id
    self.text = text
    self.language = language
  }
}

/// Curated urgent phrases (FR-037, FR-098, NFR-055).
///
/// Conformers never depend on ``LLMService`` or ``ExpansionService`` and work
/// with no model installed and no network.
public protocol UrgentPhraseProvider: AppService {
  /// Phrases for `language`, in curated order.
  func urgentPhrases(language: LanguageTag) async throws(RepositoryError) -> [UrgentPhrase]
}
