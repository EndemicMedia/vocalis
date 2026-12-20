import Foundation
import VocalisContracts

/// Deterministic shell fixtures for reuse from V2 onward (V1-T09).
///
/// Message keys are localization keys from the V1-T05 shell string table,
/// never user content, so fixtures are safe to commit and to log in test
/// names. IDs are fixed, so assertions never depend on randomness. The JSON
/// mirror in `TestFixtures/shell/shell-fixtures.json` is checked against
/// these values by `VocalisTestSupportTests`.
public enum ShellFixtures {
  // MARK: Status messages

  /// Fixed ID of ``infoMessage``.
  public static let infoMessageID = UUID(
    uuid: (
      0x53, 0x48, 0x45, 0x4C, 0x4C, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x01
    )
  )

  /// Fixed ID of ``successMessage``.
  public static let successMessageID = UUID(
    uuid: (
      0x53, 0x48, 0x45, 0x4C, 0x4C, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x02
    )
  )

  /// Fixed ID of ``warningMessage``.
  public static let warningMessageID = UUID(
    uuid: (
      0x53, 0x48, 0x45, 0x4C, 0x4C, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x03
    )
  )

  /// Fixed ID of ``errorMessage``.
  public static let errorMessageID = UUID(
    uuid: (
      0x53, 0x48, 0x45, 0x4C, 0x4C, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x04
    )
  )

  /// Fixed ID of ``unavailableMessage``.
  public static let unavailableMessageID = UUID(
    uuid: (
      0x53, 0x48, 0x45, 0x4C, 0x4C, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x05
    )
  )

  /// `shell.status.generic.info` with a fixed ID.
  public static let infoMessage = StatusMessage(
    id: infoMessageID,
    severity: .info,
    messageKey: "shell.status.generic.info"
  )

  /// `shell.status.generic.success` with a fixed ID.
  public static let successMessage = StatusMessage(
    id: successMessageID,
    severity: .success,
    messageKey: "shell.status.generic.success"
  )

  /// `shell.status.generic.warning` with a fixed ID.
  public static let warningMessage = StatusMessage(
    id: warningMessageID,
    severity: .warning,
    messageKey: "shell.status.generic.warning"
  )

  /// `shell.status.generic.error` with a fixed ID.
  public static let errorMessage = StatusMessage(
    id: errorMessageID,
    severity: .error,
    messageKey: "shell.status.generic.error"
  )

  /// `shell.status.generic.unavailable` with a fixed ID and warning severity.
  public static let unavailableMessage = StatusMessage(
    id: unavailableMessageID,
    severity: .warning,
    messageKey: "shell.status.generic.unavailable"
  )

  /// One message per severity, in ``StatusSeverity`` declaration order.
  public static var allMessages: [StatusMessage] {
    [infoMessage, successMessage, warningMessage, errorMessage]
  }

  // MARK: Factories

  /// Shell fake at `selectedDestination`, optionally with a restricted
  /// destination list or a caller-owned presenter.
  @MainActor
  public static func makeShell(
    selectedDestination: AppDestination = .home,
    destinations: [AppDestination] = AppDestination.allCases,
    statusPresenter: any StatusPresenter = FakeStatusPresenter()
  ) -> FakeShellViewModel {
    FakeShellViewModel(
      selectedDestination: selectedDestination,
      destinations: destinations,
      statusPresenter: statusPresenter
    )
  }

  /// Fresh status presenter fake with nothing shown and empty recordings.
  @MainActor
  public static func makeStatusPresenter() -> FakeStatusPresenter {
    FakeStatusPresenter()
  }
}
