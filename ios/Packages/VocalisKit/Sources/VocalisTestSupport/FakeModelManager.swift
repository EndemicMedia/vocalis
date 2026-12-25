#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic in-memory ``ModelManager``: no files, network or timers.
  ///
  /// Downloads move only when a test calls ``advanceDownload(_:by:)`` or
  /// ``failDownload(_:)``. ``setVerificationFails(_:for:)`` scripts quarantine.
  public actor FakeModelManager: ModelManager {
    public nonisolated var origin: ServiceOrigin { .fake }

    private var catalog: [ModelDescriptor]
    private var received: [String: Int64] = [:]
    private var failingVerification: Set<String> = []
    private var subscribers: [UUID: AsyncStream<ModelEvent>.Continuation] = [:]
    private var freeBytes: Int64
    private var hasPhraseData = true
    private var mode = ModelMode.balanced

    public init(models: [ModelDescriptor] = [], freeBytes: Int64 = 10_000_000_000) {
      self.catalog = models
      self.freeBytes = freeBytes
    }

    // MARK: Scripting

    public func advanceDownload(_ id: String, by bytes: Int64) throws(ModelManagerError) {
      var model = try model(id, in: [.downloading])
      let total = model.sizeBytes
      let count = min(total, received[id, default: 0] + max(bytes, 0))
      received[id] = count
      emit(.progress(id: id, ModelDownloadProgress(receivedBytes: count, totalBytes: total)))
      if count == total {
        model.installState = .downloaded
        save(model)
      }
    }

    public func failDownload(_ id: String) throws(ModelManagerError) {
      var model = try model(id, in: [.downloading])
      model.installState = .downloadFailed
      save(model)
    }

    public func setVerificationFails(_ fails: Bool, for id: String) {
      if fails {
        failingVerification.insert(id)
      } else {
        failingVerification.remove(id)
      }
    }

    /// Offers `version` in the catalog, as an app update would.
    public func offerVersion(_ version: String, for id: String) throws(ModelManagerError) {
      var model = try model(id, in: [.installed, .notInstalled])
      model.version = version
      model.installState = model.installedVersion == version ? .installed : .notInstalled
      save(model)
    }

    public func setFreeBytes(_ bytes: Int64) {
      freeBytes = bytes
    }

    public func setHasPhraseData(_ value: Bool) {
      hasPhraseData = value
    }

    // MARK: ModelManager

    public func models() async -> [ModelDescriptor] {
      catalog
    }

    public func events() async -> AsyncStream<ModelEvent> {
      let (stream, continuation) = AsyncStream<ModelEvent>.makeStream()
      let key = UUID()
      subscribers[key] = continuation
      continuation.onTermination = { [weak self] _ in
        Task { await self?.unsubscribe(key) }
      }
      return stream
    }

    public func download(_ id: String) async throws(ModelManagerError) {
      try start(model(id, in: [.notInstalled]))
    }

    public func pause(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: [.downloading])
      model.installState = .paused
      save(model)
    }

    public func resume(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: [.paused])
      model.installState = .downloading
      save(model)
    }

    public func cancel(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: [.downloading, .paused, .downloadFailed, .downloaded])
      received[id] = nil
      model.installState = .notInstalled
      model.verificationState = model.installedVersion == nil ? .unverified : .verified
      save(model)
    }

    public func retry(_ id: String) async throws(ModelManagerError) {
      let model = try model(id, in: [.downloadFailed, .notInstalled])
      guard model.installState == .downloadFailed || model.verificationState == .quarantined else {
        throw .invalidState(id: id)
      }
      try start(model)
    }

    public func verify(_ id: String) async throws(ModelManagerError) -> ModelVerificationState {
      var model = try model(id, in: [.downloaded, .installed, .loadFailed, .notInstalled])
      let isStaged = model.installState == .downloaded
      guard isStaged || model.installedVersion != nil else {
        throw .invalidState(id: id)
      }
      let passed = model.checksum != nil && !failingVerification.contains(id)
      model.verificationState = passed ? .verified : .quarantined
      if !passed {
        received[id] = nil
        model.installState = .notInstalled
        if !isStaged {
          model.installedVersion = nil
          model.installPath = nil
        }
      }
      save(model)
      return model.verificationState
    }

    public func verifyInstalled(
      _ id: String
    ) async throws(ModelManagerError) -> ModelVerificationState {
      var model = try installedModel(id)
      guard model.checksum == nil || failingVerification.contains(id) else {
        return .verified
      }
      model.installedVersion = nil
      model.installPath = nil
      if model.installState == .installed || model.installState == .loadFailed {
        model.installState = .notInstalled
        model.verificationState = .quarantined
      }
      save(model)
      return .quarantined
    }

    public func reportLoadFailure(_ id: String) async throws(ModelManagerError) {
      var model = try installedModel(id)
      if model.installState == .installed {
        model.installState = .loadFailed
        save(model)
      }
    }

    public func install(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: [.downloaded])
      guard model.verificationState == .verified else {
        throw .invalidState(id: id)
      }
      received[id] = nil
      model.previousVersion = model.installedVersion
      activate(model.version, on: &model)
    }

    public func rollback(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: [.installed, .loadFailed, .notInstalled])
      guard let previous = model.previousVersion else {
        throw .noPreviousVersion(id: id)
      }
      model.previousVersion = nil
      model.verificationState = .verified
      activate(previous, on: &model)
    }

    public func delete(_ id: String) async throws(ModelManagerError) {
      var model = try model(id, in: ModelInstallState.allCases)
      received[id] = nil
      model.installState = .notInstalled
      model.verificationState = .unverified
      model.installedVersion = nil
      model.previousVersion = nil
      model.installPath = nil
      save(model)
    }

    public func storageUsage() async throws(ModelManagerError) -> ModelStorageUsage {
      var bytes: [String: Int64] = [:]
      for model in catalog {
        var total = received[model.id, default: 0]
        if model.installedVersion != nil {
          total += model.sizeBytes
        }
        if model.previousVersion != nil {
          total += model.sizeBytes
        }
        if total > 0 {
          bytes[model.id] = total
        }
      }
      return ModelStorageUsage(bytesByModelID: bytes, appDataBytes: 0, freeBytes: freeBytes)
    }

    public func readiness(for language: LanguageTag) async -> OfflineReadiness {
      var readiness = OfflineReadiness(language: language)
      let required: [(ReadinessComponent, ModelRole)] = [(.llm, .llm), (.stt, .stt), (.tts, .tts)]
      for (component, role) in required {
        let candidates = catalog.filter { $0.role == role && $0.languages.contains(language) }
        let usable = candidates.contains {
          $0.installedVersion != nil && $0.installState != .loadFailed
        }
        if usable {
          continue
        }
        if candidates.contains(where: { $0.installState == .loadFailed }) {
          readiness.issues[component] = .loadFailed
        } else if candidates.contains(where: { $0.verificationState == .quarantined }) {
          readiness.issues[component] = .quarantined
        } else if candidates.contains(where: { $0.installState == .downloaded }) {
          readiness.issues[component] = .unverified
        } else {
          readiness.issues[component] = .missing
        }
      }
      if !hasPhraseData {
        readiness.issues[.phraseData] = .missing
      }
      return readiness
    }

    public func modelMode() async -> ModelMode {
      mode
    }

    public func setModelMode(_ mode: ModelMode) async throws(ModelManagerError) {
      self.mode = mode
      emit(.modeChanged(mode))
    }

    // MARK: Private

    private func model(
      _ id: String, in states: [ModelInstallState]
    ) throws(ModelManagerError) -> ModelDescriptor {
      guard let model = catalog.first(where: { $0.id == id }) else {
        throw .unknownModel(id: id)
      }
      guard states.contains(model.installState) else {
        throw .invalidState(id: id)
      }
      return model
    }

    private func installedModel(_ id: String) throws(ModelManagerError) -> ModelDescriptor {
      let model = try model(id, in: ModelInstallState.allCases)
      guard model.installedVersion != nil else {
        throw .invalidState(id: id)
      }
      return model
    }

    private func start(_ descriptor: ModelDescriptor) throws(ModelManagerError) {
      var model = descriptor
      guard model.sourceURL?.scheme == "https" else {
        throw .sourceNotAllowed(id: model.id)
      }
      guard model.sizeBytes <= freeBytes else {
        throw .insufficientSpace(requiredBytes: model.sizeBytes, availableBytes: freeBytes)
      }
      received[model.id] = 0
      model.installState = .downloading
      model.verificationState = .unverified
      save(model)
    }

    private func activate(_ version: String, on model: inout ModelDescriptor) {
      model.installedVersion = version
      model.installPath = "\(model.id)/\(version)"
      model.installState = version == model.version ? .installed : .notInstalled
      save(model)
    }

    private func save(_ model: ModelDescriptor) {
      guard let index = catalog.firstIndex(where: { $0.id == model.id }) else {
        return
      }
      catalog[index] = model
      emit(.updated(model))
    }

    private func emit(_ event: ModelEvent) {
      for continuation in subscribers.values {
        continuation.yield(event)
      }
    }

    private func unsubscribe(_ key: UUID) {
      subscribers[key] = nil
    }
  }
#endif
