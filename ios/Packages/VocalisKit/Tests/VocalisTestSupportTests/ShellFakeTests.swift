import Testing
import VocalisContracts
import VocalisTestSupport

/// Fake-specific behavior beyond the frozen contract tests in
/// `VocalisContractsTests`: selection recording, restricted destination
/// lists, and reset. Contract defaults (`select`, `goHome`, dismiss-by-ID)
/// are covered there against these same fakes.
@MainActor
@Suite("Shell fakes (VocalisTestSupport)")
struct ShellFakeTests {
  @Test func fakeShellConformsThroughExistential() {
    let shell: any ShellViewModel = FakeShellViewModel()
    #expect(shell.destinations == AppDestination.allCases)
    #expect(shell.selectedDestination == .home)
    #expect(shell.statusPresenter is FakeStatusPresenter)
  }

  @Test(arguments: AppDestination.allCases)
  func fakeShellFactoryStartsAtDestination(destination: AppDestination) {
    let shell = ShellFixtures.makeShell(selectedDestination: destination)
    #expect(shell.selectedDestination == destination)
    #expect(shell.selectionHistory.isEmpty)
  }

  @Test func restrictedDestinationsRejectSelectionThroughFake() {
    let shell = ShellFixtures.makeShell(destinations: [.communicate, .settings])
    shell.select(.history)
    #expect(shell.selectedDestination == .communicate)
    #expect(shell.selectionHistory.isEmpty)
    shell.select(.settings)
    #expect(shell.selectedDestination == .settings)
    #expect(shell.selectionHistory == [.settings])
    shell.goHome()
    #expect(shell.selectedDestination == .home)
  }

  @Test func directAssignmentBypassesListButIsRecorded() {
    // Contract note (V1-T01): the setter is public for @Observable
    // conformers, so the fake records direct writes too. Views must use
    // select(_:); this pins the recording so a bypass is visible in tests.
    let shell = FakeShellViewModel(destinations: [.communicate])
    shell.selectedDestination = .history
    #expect(shell.selectedDestination == .history)
    #expect(shell.selectionHistory == [.history])
  }

  @Test func clearSelectionHistoryKeepsCurrentDestination() {
    let shell = FakeShellViewModel()
    shell.select(.phrases)
    shell.clearSelectionHistory()
    #expect(shell.selectionHistory.isEmpty)
    #expect(shell.selectedDestination == .phrases)
    shell.select(.history)
    #expect(shell.selectionHistory == [.history])
  }

  @Test func callerOwnedPresenterIsTheSameInstanceThroughShell() {
    let presenter = ShellFixtures.makeStatusPresenter()
    let shell = ShellFixtures.makeShell(statusPresenter: presenter)
    shell.statusPresenter.present(ShellFixtures.errorMessage, retry: {})
    #expect(presenter.currentMessage == ShellFixtures.errorMessage)
    #expect(presenter.canRetry)
    #expect(shell.statusPresenter.currentMessage == ShellFixtures.errorMessage)
  }

  @Test func resetClearsMessageRecordingsAndRetry() {
    let presenter = FakeStatusPresenter()
    presenter.present(ShellFixtures.warningMessage, retry: {})
    presenter.dismiss()
    presenter.present(ShellFixtures.errorMessage, retry: {})
    presenter.retry()
    presenter.present(ShellFixtures.infoMessage)
    presenter.reset()
    #expect(presenter.currentMessage == nil)
    #expect(!presenter.canRetry)
    #expect(presenter.presentedMessages.isEmpty)
    #expect(presenter.dismissedMessageIDs.isEmpty)
    #expect(presenter.retriedMessageIDs.isEmpty)
  }

  @Test func resetPresenterRecordsNewMessagesFromScratch() {
    let presenter = FakeStatusPresenter()
    presenter.present(ShellFixtures.infoMessage)
    presenter.reset()
    presenter.present(ShellFixtures.successMessage)
    #expect(presenter.presentedMessages == [ShellFixtures.successMessage])
    #expect(presenter.currentMessage == ShellFixtures.successMessage)
  }

  @Test func fixturesPresentEverySeverityThroughFake() {
    let presenter = ShellFixtures.makeStatusPresenter()
    for message in ShellFixtures.allMessages {
      presenter.present(message)
      #expect(presenter.currentMessage == message)
      presenter.dismiss()
      #expect(presenter.currentMessage == nil)
    }
    #expect(presenter.presentedMessages == ShellFixtures.allMessages)
    #expect(presenter.dismissedMessageIDs == ShellFixtures.allMessages.map(\.id))
  }

  @Test func fakeAppServiceIsFakeOriginOnly() {
    let service: any AppService = FakeAppService()
    #expect(service.origin == .fake)
    #expect(AppRunMode.test.allows(service.origin))
  }
}
