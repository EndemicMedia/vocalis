import Testing
import VocalisContracts
import VocalisTestSupport

@MainActor
@Suite("ShellViewModel contract")
struct ShellViewModelContractTests {
  @Test func fakeConformsThroughExistential() {
    let shell: any ShellViewModel = FakeShellViewModel()
    #expect(shell.selectedDestination == .home)
  }

  @Test func defaultDestinationsAreAllCasesInDisplayOrder() {
    let shell: any ShellViewModel = FakeShellViewModel()
    #expect(shell.destinations == AppDestination.allCases)
  }

  @Test func defaultDestinationsContainHome() {
    let shell: any ShellViewModel = FakeShellViewModel()
    #expect(shell.destinations.contains(.home))
  }

  @Test func startsAtHomeWithEmptyHistory() {
    let shell = FakeShellViewModel()
    #expect(shell.selectedDestination == .communicate)
    #expect(shell.selectionHistory.isEmpty)
  }

  @Test(arguments: AppDestination.allCases)
  func selectShowsDestination(destination: AppDestination) {
    let shell = FakeShellViewModel()
    shell.select(destination)
    #expect(shell.selectedDestination == destination)
    #expect(shell.selectionHistory == [destination])
  }

  @Test(arguments: AppDestination.allCases)
  func isSelectedMatchesOnlyCurrentDestination(destination: AppDestination) {
    let shell = FakeShellViewModel()
    shell.select(destination)
    for candidate in AppDestination.allCases {
      #expect(shell.isSelected(candidate) == (candidate == destination))
    }
  }

  @Test func visitEveryDestinationThenGoHome() {
    let shell = FakeShellViewModel()
    for destination in AppDestination.allCases {
      shell.select(destination)
      #expect(shell.selectedDestination == destination)
    }
    shell.goHome()
    #expect(shell.selectedDestination == .home)
    #expect(shell.selectionHistory == AppDestination.allCases + [.home])
  }

  @Test(arguments: AppDestination.allCases)
  func goHomeFromAnyDestination(destination: AppDestination) {
    let shell = FakeShellViewModel(selectedDestination: destination)
    shell.goHome()
    #expect(shell.selectedDestination == .home)
    #expect(shell.isSelected(.communicate))
  }

  @Test func selectIgnoresDestinationOutsideList() {
    let shell = LimitedShell(destinations: [.communicate, .settings])
    shell.select(.history)
    #expect(shell.selectedDestination == .communicate)
    shell.select(.settings)
    #expect(shell.selectedDestination == .settings)
    shell.select(.personalize)
    #expect(shell.selectedDestination == .settings)
  }

  @Test func goHomeUsesDefaultSelectOnCustomShell() {
    let shell = LimitedShell(destinations: [.communicate, .phrases])
    shell.select(.phrases)
    shell.goHome()
    #expect(shell.selectedDestination == .home)
  }

  @Test func statusPresenterIsReachableThroughShell() {
    let presenter = FakeStatusPresenter()
    let shell: any ShellViewModel = FakeShellViewModel(statusPresenter: presenter)
    let message = StatusMessage(severity: .info, messageKey: "status.test.info")
    shell.statusPresenter.present(message)
    #expect(presenter.currentMessage == message)
    #expect(shell.statusPresenter.currentMessage == message)
  }

  @Test func defaultStatusPresenterStartsHidden() {
    let shell = FakeShellViewModel()
    #expect(shell.statusPresenter.currentMessage == nil)
    #expect(!shell.statusPresenter.canRetry)
  }
}

/// Minimal conformer with a custom destination list; relies on every other
/// default from the protocol extension.
@MainActor
private final class LimitedShell: ShellViewModel {
  let destinations: [AppDestination]
  var selectedDestination: AppDestination = .home
  let statusPresenter: any StatusPresenter = FakeStatusPresenter()

  init(destinations: [AppDestination]) {
    self.destinations = destinations
  }
}
