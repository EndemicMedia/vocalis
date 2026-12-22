import Foundation

/// The user-editable part of a custom word or name (FR-049).
public struct VocabularyContent: Hashable, Sendable, Codable {
  public static let maximumTermLength = 100

  public var term: String
  /// How to say the term, used as a prompt and TTS hint, or `nil`.
  public var pronunciationHint: String?
  public var category: String?
  public var language: LanguageTag

  public init(
    term: String,
    pronunciationHint: String? = nil,
    category: String? = nil,
    language: LanguageTag
  ) {
    self.term = term
    self.pronunciationHint = pronunciationHint
    self.category = category
    self.language = language
  }

  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(term, maximumLength: Self.maximumTermLength)
    for optional in [pronunciationHint, category] {
      if let optional {
        try ContentLimits.validate(optional, maximumLength: Self.maximumTermLength)
      }
    }
  }
}

/// One stored vocabulary entry.
public struct VocabularyItem: Identifiable, Hashable, Sendable, Codable {
  public let id: UUID
  public let content: VocabularyContent
  public let updatedAt: Date

  public init(id: UUID, content: VocabularyContent, updatedAt: Date) {
    self.id = id
    self.content = content
    self.updatedAt = updatedAt
  }
}

/// Custom vocabulary storage (FR-049). Same atomicity, verbatim, content-free
/// and local-only rules as ``ProfileRepository``.
public protocol VocabularyRepository: AppService {
  /// Entries in the order added; `nil` language returns all.
  func vocabulary(language: LanguageTag?) async throws(RepositoryError) -> [VocabularyItem]

  @discardableResult
  func addVocabulary(_ content: VocabularyContent) async throws(RepositoryError) -> VocabularyItem

  /// - Throws: validation errors, then ``RepositoryError/notFound(id:)``.
  @discardableResult
  func updateVocabulary(id: UUID, with content: VocabularyContent) async throws(RepositoryError)
    -> VocabularyItem

  /// - Throws: ``RepositoryError/notFound(id:)``.
  func deleteVocabulary(id: UUID) async throws(RepositoryError)
}
