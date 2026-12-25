#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for ``PersonalizationFeedbackStore``.
  public actor FakePersonalizationFeedbackStore: PersonalizationFeedbackStore {
    public nonisolated var origin: ServiceOrigin { .fake }

    /// Newest first.
    private var items: [LearnedPreference] = []

    public init() {}

    /// Removes every record.
    public func reset() { items = [] }

    @discardableResult
    public func record(_ draft: FeedbackDraft) async throws(RepositoryError) -> LearnedPreference {
      try draft.validate()
      let now = Date()
      let item = LearnedPreference(
        id: UUID(), kind: draft.kind, text: draft.text, language: draft.language,
        styleProfileID: draft.styleProfileID, createdAt: now, updatedAt: now)
      items.insert(item, at: 0)
      return item
    }

    public func learnedPreferences() async throws(RepositoryError) -> LearnedPreferencesView {
      LearnedPreferencesView(items: items)
    }

    @discardableResult
    public func updateLearnedPreference(id: UUID, text: String) async throws(RepositoryError)
      -> LearnedPreference
    {
      try ContentLimits.validate(text)
      let index = try index(of: id)
      let old = items[index]
      items[index] = LearnedPreference(
        id: id, kind: old.kind, text: text, language: old.language,
        styleProfileID: old.styleProfileID, createdAt: old.createdAt, updatedAt: Date())
      return items[index]
    }

    public func deleteLearnedPreference(id: UUID) async throws(RepositoryError) {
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
