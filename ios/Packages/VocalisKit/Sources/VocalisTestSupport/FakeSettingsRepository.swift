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
  private let behavior = ScriptedCallBehavior()

  /// Number of calls that changed stored settings. No-ops and failed calls
  /// do not count.
  public private(set) var writeCount = 0

  /// Creates the fake holding `settings`.
  public init(settings: AppSettings = UITestLocalDataConfiguration.current.settingsSeed) {
    self.current = UITestLocalDataConfiguration.current.load(
      AppSettings.self, fileName: UITestLocalDataConfiguration.settingsFileName, seed: settings)
  }

  /// Queues `error` for the next `operation` call. See
  /// ``ScriptedCallBehavior``.
  public func injectError(_ error: RepositoryError, for operation: FakeRepositoryOperation) async {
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

  /// Writes the current settings to the UI-test store, when one is configured.
  private func persist() {
    UITestLocalDataConfiguration.current.save(
      current, fileName: UITestLocalDataConfiguration.settingsFileName)
  }
}
