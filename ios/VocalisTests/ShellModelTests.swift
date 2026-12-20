import Observation
import VocalisContracts
import XCTest

@testable import Vocalis

/// Hosted tests for the shell state in `AppShellModel` and
/// `AppStatusPresenter` (V1-T03).
@MainActor
final class ShellModelTests: XCTestCase {
  func testStartsAtHomeWithAllDestinationsInOrder() {
    let shell = AppShellModel()
    XCTAssertEqual(shell.selectedDestination, .home)
    XCTAssertEqual(shell.selectedDestination, .communicate)
    XCTAssertEqual(shell.destinations, AppDestination.allCases)
    XCTAssertTrue(shell.destinations.contains(.home))
  }

  func testSelectShowsEveryDestination() {
    let shell = AppShellModel()
    for destination in AppDestination.allCases {
      shell.select(destination)
      XCTAssertEqual(shell.selectedDestination, destination)
      XCTAssertTrue(shell.isSelected(destination))
      for other in AppDestination.allCases where other != destination {
        XCTAssertFalse(shell.isSelected(other), other.rawValue)
      }
    }
  }

  func testVisitEveryDestinationThenGoHome() {
    let shell: any ShellViewModel = AppShellModel()
    for destination in shell.destinations {
      shell.select(destination)
      XCTAssertEqual(shell.selectedDestination, destination)
    }
    XCTAssertEqual(shell.selectedDestination, .settings)
    shell.goHome()
    XCTAssertEqual(shell.selectedDestination, .communicate)
  }

  func testStartsAtGivenDestination() {
    let shell = AppShellModel(selectedDestination: .history)
    XCTAssertEqual(shell.selectedDestination, .history)
    shell.goHome()
    XCTAssertEqual(shell.selectedDestination, .home)
  }

  func testDefaultStatusPresenterIsAppPresenterAndStartsHidden() {
    let shell = AppShellModel()
    XCTAssertTrue(shell.statusPresenter is AppStatusPresenter)
    XCTAssertNil(shell.statusPresenter.currentMessage)
    XCTAssertFalse(shell.statusPresenter.canRetry)
  }

  func testSelectionChangeIsObservableThroughExistential() {
    let shell: any ShellViewModel = AppShellModel()
    let changes = ChangeCounter()
    withObservationTracking {
      _ = shell.selectedDestination
    } onChange: {
      changes.record()
    }
    shell.select(.phrases)
    XCTAssertEqual(changes.count, 1)
    XCTAssertEqual(shell.selectedDestination, .phrases)
  }

  func testStatusChangeIsObservableThroughShell() {
    let shell: any ShellViewModel = AppShellModel()
    let changes = ChangeCounter()
    withObservationTracking {
      _ = shell.statusPresenter.currentMessage
    } onChange: {
      changes.record()
    }
    shell.statusPresenter.present(StatusMessage(severity: .info, messageKey: "status.test"))
    XCTAssertEqual(changes.count, 1)
  }

  func testPresentShowsMessageWithoutRetry() {
    let presenter = AppStatusPresenter()
    let message = StatusMessage(severity: .warning, messageKey: "status.test")
    presenter.present(message)
    XCTAssertEqual(presenter.currentMessage, message)
    XCTAssertFalse(presenter.canRetry)
  }

  func testPresentReplacesMessageAndRetryAction() {
    let presenter = AppStatusPresenter()
    let retries = ChangeCounter()
    presenter.present(StatusMessage(severity: .error, messageKey: "status.first")) {
      retries.record()
    }
    XCTAssertTrue(presenter.canRetry)

    let second = StatusMessage(severity: .info, messageKey: "status.second")
    presenter.present(second)
    XCTAssertEqual(presenter.currentMessage, second)
    XCTAssertFalse(presenter.canRetry)
    presenter.retry()
    XCTAssertEqual(retries.count, 0)
    XCTAssertEqual(presenter.currentMessage, second)
  }

  func testDismissHidesMessageAndDropsRetry() {
    let presenter = AppStatusPresenter()
    let retries = ChangeCounter()
    presenter.present(StatusMessage(severity: .error, messageKey: "status.test")) {
      retries.record()
    }
    presenter.dismiss()
    XCTAssertNil(presenter.currentMessage)
    XCTAssertFalse(presenter.canRetry)
    presenter.retry()
    XCTAssertEqual(retries.count, 0)
  }

  func testDismissWithNothingShownDoesNothing() {
    let presenter = AppStatusPresenter()
    presenter.dismiss()
    XCTAssertNil(presenter.currentMessage)
  }

  func testRetryHidesMessageThenRunsActionOnce() {
    let presenter = AppStatusPresenter()
    let retries = ChangeCounter()
    presenter.present(StatusMessage(severity: .error, messageKey: "status.test")) {
      retries.record(visibleMessage: presenter.currentMessage)
    }
    presenter.retry()
    XCTAssertEqual(retries.count, 1)
    XCTAssertEqual(retries.visibleMessages, [nil])
    XCTAssertNil(presenter.currentMessage)
    presenter.retry()
    XCTAssertEqual(retries.count, 1)
  }

  func testRetryActionCanPresentNewMessage() {
    let presenter = AppStatusPresenter()
    let followUp = StatusMessage(severity: .success, messageKey: "status.done")
    presenter.present(StatusMessage(severity: .error, messageKey: "status.failed")) {
      presenter.present(followUp)
    }
    presenter.retry()
    XCTAssertEqual(presenter.currentMessage, followUp)
    XCTAssertFalse(presenter.canRetry)
  }

  func testDismissByStaleIDKeepsNewerMessage() {
    let presenter = AppStatusPresenter()
    let first = StatusMessage(severity: .info, messageKey: "status.first")
    let second = StatusMessage(severity: .info, messageKey: "status.second")
    presenter.present(first)
    presenter.present(second)
    presenter.dismiss(messageID: first.id)
    XCTAssertEqual(presenter.currentMessage, second)
    presenter.dismiss(messageID: second.id)
    XCTAssertNil(presenter.currentMessage)
  }
}

/// Counts observation and retry callbacks, which run synchronously on the
/// main thread.
@MainActor
private final class ChangeCounter {
  private(set) var count = 0
  private(set) var visibleMessages: [StatusMessage?] = []

  nonisolated func record() {
    MainActor.assumeIsolated {
      count += 1
    }
  }

  func record(visibleMessage: StatusMessage?) {
    count += 1
    visibleMessages.append(visibleMessage)
  }
}
