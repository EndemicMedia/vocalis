#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for ``ContextPresetRepository``.
  public actor FakeContextPresetRepository: ContextPresetRepository {
    public nonisolated var origin: ServiceOrigin { .fake }

    private var presets = ContextPreset.builtIns
    private var selectedID: UUID?

    public init() {}

    /// Restores the shipped state.
    public func reset() {
      presets = ContextPreset.builtIns
      selectedID = nil
    }

    public func contextPresets() async throws(RepositoryError) -> [ContextPreset] { presets }

    public func selectedContextPreset() async throws(RepositoryError) -> ContextPreset? {
      presets.first { $0.id == selectedID }
    }

    public func selectContextPreset(id: UUID?) async throws(RepositoryError) {
      if let id { _ = try index(of: id) }
      selectedID = id
    }

    @discardableResult
    public func addContextPreset(_ content: ContextPresetContent) async throws(RepositoryError)
      -> ContextPreset
    {
      try content.validate()
      let preset = ContextPreset(id: UUID(), kind: .custom, content: content, updatedAt: Date())
      presets.append(preset)
      return preset
    }

    @discardableResult
    public func updateContextPreset(id: UUID, with content: ContextPresetContent)
      async throws(RepositoryError) -> ContextPreset
    {
      try content.validate()
      let index = try index(of: id)
      presets[index] = ContextPreset(
        id: id, kind: presets[index].kind, content: content, updatedAt: Date())
      return presets[index]
    }

    public func deleteContextPreset(id: UUID) async throws(RepositoryError) {
      let index = try index(of: id)
      if let shipped = ContextPreset.builtIns.first(where: { $0.id == id }) {
        presets[index] = shipped
      } else {
        presets.remove(at: index)
        if selectedID == id { selectedID = nil }
      }
    }

    private func index(of id: UUID) throws(RepositoryError) -> Int {
      guard let index = presets.firstIndex(where: { $0.id == id }) else {
        throw .notFound(id: id)
      }
      return index
    }
  }
#endif
