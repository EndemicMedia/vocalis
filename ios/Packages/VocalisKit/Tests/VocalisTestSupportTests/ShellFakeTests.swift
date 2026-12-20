import Testing
import VocalisContracts
import VocalisTestSupport

/// Fake-specific behavior beyond the frozen contract tests in
/// `VocalisContractsTests`: selection recording, restricted destination
/// lists, and reset.
///
/// R on V1-T09: `FakeShellViewModel` must stay the default conformer so
/// protocol-extension defaults keep real coverage. Restricted-list
/// behavior lives on `RestrictedFakeShellViewModel`, and the minimal
/// conformer below pins the extension defaults independently of any fake.
@MainActor
@Suite("Shell fakes (VocalisTestSupport)")
struct ShellFakeTests {
  @Test func fakeShellConformsThroughExistential() {
    let shell: any ShellViewModel = FakeShellViewModel()
    #expect(shell.destinations == AppDestination.allCases)
    #expect(shell.selectedDestination == .home)
    #expect(shell.statusPresenter is FakeStatusPresenter)
  }

  @Test func minimalConformerUsesProtocolExtensionDefaults() {
    // MinimalShell implements only the requirements; destinations, select,
    // isSelected, and goHome all come from the protocol extension.
    let shell = MinimalShell()
    #expect(shell.destinations == AppDestination.allCases)
    for destination in AppDestination.allCases {
      shell.select(destination)
      #expect(shell.selectedDestination == destination)
      #expect(shell.isSelected(destination))
    }
    shell.goHome()
    #expect(shell.selectedDestination == .home)
  }

  @Test func fakeShellUsesProtocolExtensionDefaults() {
    // FakeShellViewModel provides no destinations/select/goHome of its own,
    // so these assertions cover the extension defaults, not fake code.
    let shell = FakeShellViewModel()
    #expect(shell.destinations == AppDestination.allCases)
    shell.select(.history)
    #expect(shell.selectedDestination == .history)
    #expect(shell.isSelected(.history))
    shell.goHome()
    #expect(shell.selectedDestination == .home)
    #expect(shell.selectionHistory == [.history, .home])
  }

  @Test(arguments: AppDestination.allCases)
  func fakeShellFactoryStartsAtDestination(destination: AppDestination) {
    let shell = ShellFixtures.makeShell(selectedDestination: destination)
    #expect(shell.selectedDestination == destination)
    #expect(shell.destinations == AppDestination.allCases)
    #expect(shell.selectionHistory.isEmpty)
  }

  @Test func restrictedDestinationsRejectSelectionThroughFake() throws {
    let shell = try ShellFixtures.makeRestrictedShell(destinations: [.communicate, .settings])
    #expect(shell.destinations == [.communicate, .settings])
    shell.select(.history)
    #expect(shell.selectedDestination == .communicate)
    #expect(shell.selectionHistory.isEmpty)
    shell.select(.settings)
    #expect(shell.selectedDestination == .settings)
    #expect(shell.selectionHistory == [.settings])
    shell.goHome()
    #expect(shell.selectedDestination == .home)
  }

  @Test(arguments: [[AppDestination](), [.phrases], [.history, .settings], [.personalize]])
  func restrictedFakeRejectsListMissingHome(destinations: [AppDestination]) {
    // Regression (R on V1-T09): the contract requires destinations to
    // contain home; a missing-home list must be refused, not accepted.
    #expect(
      throws: RestrictedFakeShellError.missingHome
    ) {
      _ = try RestrictedFakeShellViewModel(destinations: destinations)
    }
  }

  @Test func restrictedFactoryRejectsListMissingHome() {
    #expect(
      throws: RestrictedFakeShellError.missingHome
    ) {
      _ = try ShellFixtures.makeRestrictedShell(destinations: [.phrases, .settings])
    }
  }

  @Test func restrictedFakeAcceptsHomeAtAnyPosition() throws {
    let shell = try RestrictedFakeShellViewModel(destinations: [.settings, .communicate])
    #expect(shell.destinations.contains(.home))
    shell.select(.settings)
    shell.goHome()
    #expect(shell.selectedDestination == .home)
  }

  @Test func directAssignmentBypassesListButIsRecorded() throws {
    // Contract note (V1-T01): the setter is public for @Observable
    // conformers, so the fake records direct writes too. Views must use
    // select(_:); this pins the recording so a bypass is visible in tests.
    let shell = try RestrictedFakeShellViewModel(destinations: [.communicate])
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

/// Smallest possible conformer: only the protocol requirements. Everything
/// else (`destinations`, `select(_:)`, `isSelected(_:)`, `goHome()`) is the
/// frozen protocol-extension default, so this type proves the defaults
/// independently of `FakeShellViewModel` (R on V1-T09).
@MainActor
private final class MinimalShell: ShellViewModel {
  var selectedDestination: AppDestination = .home
  let statusPresenter: any StatusPresenter = FakeStatusPresenter()
}
