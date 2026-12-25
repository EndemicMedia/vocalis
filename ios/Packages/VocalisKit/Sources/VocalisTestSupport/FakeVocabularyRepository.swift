#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for ``VocabularyRepository``.
  public actor FakeVocabularyRepository: VocabularyRepository {
    public nonisolated var origin: ServiceOrigin { .fake }

    private var items: [VocabularyItem] = []

    public init() {}

    /// Removes every entry.
    public func reset() { items = [] }

    public func vocabulary(language: LanguageTag?) async throws(RepositoryError)
      -> [VocabularyItem]
    {
      items.filter { language == nil || $0.content.language == language }
    }

    @discardableResult
    public func addVocabulary(_ content: VocabularyContent) async throws(RepositoryError)
      -> VocabularyItem
    {
      try content.validate()
      let item = VocabularyItem(id: UUID(), content: content, updatedAt: Date())
      items.append(item)
      return item
    }

    @discardableResult
    public func updateVocabulary(id: UUID, with content: VocabularyContent)
      async throws(RepositoryError) -> VocabularyItem
    {
      try content.validate()
      let index = try index(of: id)
      items[index] = VocabularyItem(id: id, content: content, updatedAt: Date())
      return items[index]
    }

    public func deleteVocabulary(id: UUID) async throws(RepositoryError) {
      items.remove(at: try index(of: id))
    }

    private func index(of id: UUID) throws(RepositoryError) -> Int {
      guard let index = items.firstIndex(where: { $0.id == id }) else {
        throw .notFound(id: id)
      }
      return index
    }
  }
#endif
