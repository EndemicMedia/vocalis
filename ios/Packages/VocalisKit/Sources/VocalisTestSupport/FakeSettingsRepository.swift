#if DEBUG
  import Foundation
  import VocalisContracts

  /// In-memory fake for the ``SettingsRepository`` contract.
  ///
  /// Deterministic inside the actor. Starts from the given settings, by
  /// default the fresh-install ``LocalDataFixtures/defaultSettings``.
  ///
  /// Scriptable delays and error injection follow ``ScriptedCallBehavior``;
  /// a scripted error fires before validation and mutation, so a failed
  /// call leaves the stored settings unchanged.
  public actor FakeSettingsRepository: SettingsRepository {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    private var current: AppSettings
    private var preferences: FakePreferences
    private let behavior = ScriptedCallBehavior()

    /// Number of calls that changed stored settings. No-ops and failed calls
    /// do not count.
    public private(set) var writeCount = 0

    /// Creates the fake holding `settings`. First run counts as finished unless
    /// `firstRun` says otherwise, so tests that do not look at it never meet it.
    public init(
      settings: AppSettings = UITestLocalDataConfiguration.current.settingsSeed,
      conversation: ConversationSettings = ConversationSettings(),
      personalization: PersonalizationBasics = PersonalizationBasics(),
      firstRun: FirstRunProgress = .finished
    ) {
      self.preferences = UITestLocalDataConfiguration.current.load(
        FakePreferences.self, fileName: FakePreferences.fileName,
        seed: FakePreferences(
          conversation: conversation, personalization: personalization, firstRun: firstRun))
      self.current = UITestLocalDataConfiguration.current.load(
        AppSettings.self, fileName: UITestLocalDataConfiguration.settingsFileName, seed: settings)
    }

    /// Queues `error` for the next `operation` call. See
    /// ``ScriptedCallBehavior``.
    public func injectError(_ error: RepositoryError, for operation: FakeRepositoryOperation) async
    {
      await behavior.injectError(error, for: operation)
    }

    /// Suspends every `operation` call for `duration`. See
    /// ``ScriptedCallBehavior``.
    public func setDelay(_ duration: Duration, for operation: FakeRepositoryOperation) async {
      await behavior.setDelay(duration, for: operation)
    }

    /// Number of `operation` calls seen so far.
    public func callCount(for operation: FakeRepositoryOperation) async -> Int {
      await behavior.callCount(for: operation)
    }

    /// Drops every queued error and delay; call counts are kept.
    public func clearScriptedCalls() async {
      await behavior.clearScriptedCalls()
    }

    public func settings() async throws(RepositoryError) -> AppSettings {
      try await behavior.prepare(.settingsRead)
      return current
    }

    @discardableResult
    public func setHistoryEnabled(_ isEnabled: Bool) async throws(RepositoryError) -> AppSettings {
      try await behavior.prepare(.settingsSetHistoryEnabled)
      guard current.isHistoryEnabled != isEnabled else {
        return current
      }
      current = AppSettings(isHistoryEnabled: isEnabled, profile: current.profile)
      writeCount += 1
      persist()
      return current
    }

    @discardableResult
    public func setProfileBasics(_ profile: ProfileBasics) async throws(RepositoryError)
      -> AppSettings
    {
      try await behavior.prepare(.settingsSetProfile)
      try profile.validate()
      guard current.profile != profile else {
        return current
      }
      current = AppSettings(isHistoryEnabled: current.isHistoryEnabled, profile: profile)
      writeCount += 1
      persist()
      return current
    }

    public func conversationSettings() async throws(RepositoryError) -> ConversationSettings {
      try await behavior.prepare(.settingsRead)
      var settings = preferences.conversation
      settings.isHistoryEnabled = current.isHistoryEnabled
      return settings
    }

    public func setConversationSettings(_ settings: ConversationSettings)
      async throws(RepositoryError)
    {
      try await behavior.prepare(.settingsSetConversation)
      var updated = settings
      updated.isHistoryEnabled = preferences.conversation.isHistoryEnabled
      var next = preferences
      next.conversation = updated
      store(next)
    }

    public func personalizationBasics() async throws(RepositoryError) -> PersonalizationBasics {
      try await behavior.prepare(.settingsRead)
      return preferences.personalization
    }

    public func setPersonalizationBasics(_ basics: PersonalizationBasics)
      async throws(RepositoryError)
    {
      try await behavior.prepare(.settingsSetPersonalization)
      try basics.validate()
      var next = preferences
      next.personalization = basics
      store(next)
    }

    public func firstRunProgress() async throws(RepositoryError) -> FirstRunProgress {
      try await behavior.prepare(.settingsRead)
      return preferences.firstRun
    }

    public func setFirstRunProgress(_ progress: FirstRunProgress)
      async throws(RepositoryError)
    {
      try await behavior.prepare(.settingsSetFirstRun)
      var next = preferences
      next.firstRun = progress
      store(next)
    }

    private func store(_ next: FakePreferences) {
      guard next != preferences else { return }
      preferences = next
      writeCount += 1
      UITestLocalDataConfiguration.current.save(next, fileName: FakePreferences.fileName)
    }

    /// Writes the current settings to the UI-test store, when one is configured.
    private func persist() {
      UITestLocalDataConfiguration.current.save(
        current, fileName: UITestLocalDataConfiguration.settingsFileName)
    }
  }

  private struct FakePreferences: Codable, Equatable {
    static let fileName = "preferences.json"

    var conversation: ConversationSettings
    var personalization: PersonalizationBasics
    var firstRun: FirstRunProgress
  }
#endif
