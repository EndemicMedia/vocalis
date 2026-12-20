import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("StatusMessage")
struct StatusMessageTests {
  @Test func severitiesAreFrozenInOrder() {
    #expect(StatusSeverity.allCases == [.info, .success, .warning, .error])
    #expect(
      StatusSeverity.allCases.map(\.rawValue) == ["info", "success", "warning", "error"]
    )
  }

  @Test func storesFields() {
    let id = UUID()
    let message = StatusMessage(id: id, severity: .warning, messageKey: "status.test.warning")
    #expect(message.id == id)
    #expect(message.severity == .warning)
    #expect(message.messageKey == "status.test.warning")
  }

  @Test func sameKeyWithNewIDIsNewMessage() {
    let first = StatusMessage(severity: .error, messageKey: "status.test.error")
    let second = StatusMessage(severity: .error, messageKey: "status.test.error")
    #expect(first.id != second.id)
    #expect(first != second)
  }

  @Test func equalWhenAllFieldsMatch() {
    let id = UUID()
    let first = StatusMessage(id: id, severity: .success, messageKey: "status.test.success")
    let second = StatusMessage(id: id, severity: .success, messageKey: "status.test.success")
    #expect(first == second)
  }
}

@MainActor
@Suite("StatusPresenter contract")
struct StatusPresenterContractTests {
  @Test func fakeConformsThroughExistentialAndStartsHidden() {
    let presenter: any StatusPresenter = FakeStatusPresenter()
    #expect(presenter.currentMessage == nil)
    #expect(!presenter.canRetry)
  }

  @Test(arguments: StatusSeverity.allCases)
  func presentWithoutRetryShowsMessage(severity: StatusSeverity) {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: severity, messageKey: "status.test.\(severity)")
    presenter.present(message)
    #expect(presenter.currentMessage == message)
    #expect(!presenter.canRetry)
    #expect(presenter.presentedMessages == [message])
  }

  @Test func presentReplacesMessageAndRetryAction() {
    let presenter = FakeStatusPresenter()
    let first = StatusMessage(severity: .error, messageKey: "status.test.first")
    let second = StatusMessage(severity: .info, messageKey: "status.test.second")
    presenter.present(first, retry: {})
    #expect(presenter.canRetry)
    presenter.present(second)
    #expect(presenter.currentMessage == second)
    #expect(!presenter.canRetry)
    #expect(presenter.presentedMessages == [first, second])
  }

  @Test func dismissHidesMessageAndDropsRetry() {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .error, messageKey: "status.test.error")
    let counter = RetryCounter()
    presenter.present(message, retry: { counter.count += 1 })
    presenter.dismiss()
    #expect(presenter.currentMessage == nil)
    #expect(!presenter.canRetry)
    #expect(presenter.dismissedMessageIDs == [message.id])
    presenter.retry()
    #expect(counter.count == 0)
  }

  @Test func dismissWithNothingShownDoesNothing() {
    let presenter = FakeStatusPresenter()
    presenter.dismiss()
    #expect(presenter.currentMessage == nil)
    #expect(presenter.dismissedMessageIDs.isEmpty)
  }

  @Test func retryHidesMessageThenRunsActionOnce() {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .error, messageKey: "status.test.error")
    let counter = RetryCounter()
    presenter.present(message, retry: { counter.count += 1 })
    presenter.retry()
    #expect(counter.count == 1)
    #expect(presenter.currentMessage == nil)
    #expect(!presenter.canRetry)
    #expect(presenter.retriedMessageIDs == [message.id])
    presenter.retry()
    #expect(counter.count == 1)
  }

  @Test func retryActionCanPresentNewMessage() {
    let presenter = FakeStatusPresenter()
    let failed = StatusMessage(severity: .error, messageKey: "status.test.failed")
    let failedAgain = StatusMessage(severity: .error, messageKey: "status.test.failedAgain")
    presenter.present(failed, retry: { presenter.present(failedAgain) })
    presenter.retry()
    #expect(presenter.currentMessage == failedAgain)
    #expect(presenter.presentedMessages == [failed, failedAgain])
  }

  @Test func retryWithoutActionDoesNothing() {
    let presenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .warning, messageKey: "status.test.warning")
    presenter.present(message)
    presenter.retry()
    #expect(presenter.currentMessage == message)
    #expect(presenter.retriedMessageIDs.isEmpty)
  }

  @Test func dismissByMatchingIDHidesMessage() {
    let presenter: any StatusPresenter = FakeStatusPresenter()
    let message = StatusMessage(severity: .info, messageKey: "status.test.info")
    presenter.present(message)
    presenter.dismiss(messageID: message.id)
    #expect(presenter.currentMessage == nil)
  }

  @Test func dismissByStaleIDKeepsNewerMessage() {
    let presenter = FakeStatusPresenter()
    let old = StatusMessage(severity: .warning, messageKey: "status.test.old")
    let newer = StatusMessage(severity: .error, messageKey: "status.test.newer")
    presenter.present(old)
    presenter.present(newer, retry: {})
    presenter.dismiss(messageID: old.id)
    #expect(presenter.currentMessage == newer)
    #expect(presenter.canRetry)
    #expect(presenter.dismissedMessageIDs.isEmpty)
  }
}

@MainActor
private final class RetryCounter {
  var count = 0
}
