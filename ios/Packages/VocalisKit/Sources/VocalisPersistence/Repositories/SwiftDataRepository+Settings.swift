import Foundation
import SwiftData
import VocalisContracts

// MARK: - SettingsRepository

extension SwiftDataRepository {
  public func settings() throws(RepositoryError) -> AppSettings {
    let context = ModelContext(container)
    return try currentSettings(in: context)
  }

  @discardableResult
  public func setHistoryEnabled(
    _ isEnabled: Bool
  ) throws(RepositoryError) -> AppSettings {
    try mutate { context throws(RepositoryError) in
      let current = try currentSettings(in: context)
      guard current.isHistoryEnabled != isEnabled else {
        return (current, false)
      }
      let updated = AppSettings(
        isHistoryEnabled: isEnabled,
        profile: current.profile
      )
      try store(updated, in: context)
      return (updated, true)
    }
  }

  @discardableResult
  public func setProfileBasics(
    _ profile: ProfileBasics
  ) throws(RepositoryError) -> AppSettings {
    try profile.validate()
    return try mutate { context throws(RepositoryError) in
      let current = try currentSettings(in: context)
      guard current.profile != profile else {
        return (current, false)
      }
      let updated = AppSettings(
        isHistoryEnabled: current.isHistoryEnabled,
        profile: profile
      )
      try store(updated, in: context)
      return (updated, true)
    }
  }
}
