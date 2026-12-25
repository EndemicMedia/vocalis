#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for ``ProfileRepository``.
  ///
  /// Pass the sibling fakes so a reset reaches them, as one live store would.
  public actor FakeProfileRepository: ProfileRepository {
    public nonisolated var origin: ServiceOrigin { .fake }

    private var styles = StyleProfile.builtIns
    private var activeID: UUID?
    private var preferences = CommunicationPreferences()
    private let contextPresetFake: FakeContextPresetRepository?
    private let vocabularyFake: FakeVocabularyRepository?
    private let feedbackFake: FakePersonalizationFeedbackStore?
    private let settings: (any SettingsRepository)?

    public init(
      contextPresets: FakeContextPresetRepository? = nil,
      vocabulary: FakeVocabularyRepository? = nil,
      feedback: FakePersonalizationFeedbackStore? = nil,
      settings: (any SettingsRepository)? = nil
    ) {
      self.contextPresetFake = contextPresets
      self.vocabularyFake = vocabulary
      self.feedbackFake = feedback
      self.settings = settings
    }

    public func styleProfiles() async throws(RepositoryError) -> [StyleProfile] { styles }

    public func activeStyleProfile() async throws(RepositoryError) -> StyleProfile? {
      styles.first { $0.id == activeID }
    }

    public func selectStyleProfile(id: UUID?) async throws(RepositoryError) {
      if let id { _ = try index(of: id) }
      activeID = id
    }

    @discardableResult
    public func addStyleProfile(_ content: StyleContent) async throws(RepositoryError)
      -> StyleProfile
    {
      try content.validate()
      let style = StyleProfile(id: UUID(), kind: .custom, content: content, updatedAt: Date())
      styles.append(style)
      return style
    }

    @discardableResult
    public func updateStyleProfile(id: UUID, with content: StyleContent)
      async throws(RepositoryError) -> StyleProfile
    {
      try content.validate()
      let index = try index(of: id)
      styles[index] = StyleProfile(
        id: id, kind: styles[index].kind, content: content, updatedAt: Date())
      return styles[index]
    }

    public func deleteStyleProfile(id: UUID) async throws(RepositoryError) {
      let index = try index(of: id)
      if let shipped = StyleProfile.builtIns.first(where: { $0.id == id }) {
        styles[index] = shipped
      } else {
        styles.remove(at: index)
        if activeID == id { activeID = nil }
      }
    }

    public func communicationPreferences() async throws(RepositoryError)
      -> CommunicationPreferences
    {
      preferences
    }

    public func setCommunicationPreferences(_ preferences: CommunicationPreferences)
      async throws(RepositoryError)
    {
      self.preferences = preferences
    }

    public func resetPersonalization(_ classes: Set<PersonalizationDataClass>)
      async throws(RepositoryError)
    {
      if classes.contains(.profile) {
        if let settings {
          var basics = try await settings.profileBasics()
          basics.displayName = nil
          try await settings.setProfileBasics(basics)
        }
        preferences = CommunicationPreferences()
      }
      if classes.contains(.styles) {
        styles = StyleProfile.builtIns
        activeID = nil
      }
      if classes.contains(.contextPresets) { await contextPresetFake?.reset() }
      if classes.contains(.vocabulary) { await vocabularyFake?.reset() }
      if classes.contains(.feedback) { await feedbackFake?.reset() }
    }

    private func index(of id: UUID) throws(RepositoryError) -> Int {
      guard let index = styles.firstIndex(where: { $0.id == id }) else {
        throw .notFound(id: id)
      }
      return index
    }
  }
#endif
