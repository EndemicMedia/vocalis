import Foundation
import VocalisContracts

/// In-memory fake for the ``SettingsRepository`` contract.
///
/// Deterministic and synchronous inside the actor. Starts from the given
/// settings, by default the fresh-install
/// ``LocalDataFixtures/defaultSettings``.
public actor FakeSettingsRepository: SettingsRepository {
  /// Always ``ServiceOrigin/fake``.
  public nonisolated var origin: ServiceOrigin { .fake }

  private var current: AppSettings

  /// Number of calls that changed stored settings. No-ops and failed calls
  /// do not count.
  public private(set) var writeCount = 0

  /// Creates the fake holding `settings`.
  public init(settings: AppSettings = LocalDataFixtures.defaultSettings) {
    self.current = settings
  }

  public func settings() throws(RepositoryError) -> AppSettings {
    current
  }

  @discardableResult
  public func setHistoryEnabled(_ isEnabled: Bool) throws(RepositoryError) -> AppSettings {
    guard current.isHistoryEnabled != isEnabled else {
      return current
    }
    current = AppSettings(isHistoryEnabled: isEnabled, profile: current.profile)
    writeCount += 1
    return current
  }

  @discardableResult
  public func setProfileBasics(_ profile: ProfileBasics) throws(RepositoryError) -> AppSettings {
    try profile.validate()
    guard current.profile != profile else {
      return current
    }
    current = AppSettings(isHistoryEnabled: current.isHistoryEnabled, profile: profile)
    writeCount += 1
    return current
  }
}
