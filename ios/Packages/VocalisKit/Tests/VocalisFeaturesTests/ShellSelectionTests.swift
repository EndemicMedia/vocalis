import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

@testable import VocalisFeatures

/// Drives the selection code the navigation layouts use. The sidebar `List`
/// writes through `optionalBinding` and the bottom bar calls `select(_:)`;
/// both are exercised here. Real taps on the rendered views are covered by the
/// A4 UI tests (E2E-01, V1-T10).
@Suite("ShellSelection")
@MainActor
struct ShellSelectionTests {
  /// Shell that offers only some destinations, to test rejection.
  @MainActor
  final class LimitedShell: ShellViewModel {
    var selectedDestination: AppDestination = .home
    let statusPresenter: any StatusPresenter = FakeStatusPresenter()
    var destinations: [AppDestination] { [.communicate, .settings] }
  }

  @Test func startsAtTheShellDestination() {
    #expect(ShellSelection(shell: FakeShellViewModel()).current == .communicate)
    #expect(
      ShellSelection(shell: FakeShellViewModel(selectedDestination: .history)).current == .history)
  }

  @Test(arguments: AppDestination.allCases)
  func sidebarBindingWriteSelectsThroughTheShell(destination: AppDestination) {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    let binding = selection.optionalBinding(for: shell)
    binding.wrappedValue = destination
    #expect(shell.selectedDestination == destination)
    #expect(selection.current == destination)
    #expect(binding.wrappedValue == destination)
  }

  @Test func visitingEveryDestinationThroughTheBindingThenReturningHome() {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    let binding = selection.optionalBinding(for: shell)
    for destination in AppDestination.allCases {
      binding.wrappedValue = destination
      #expect(selection.current == destination)
    }
    #expect(shell.selectionHistory == AppDestination.allCases)
    binding.wrappedValue = .home
    #expect(selection.current == .communicate)
    #expect(shell.selectedDestination == .communicate)
  }

  @Test func bottomBarSelectGoesThroughTheShell() {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    selection.select(.phrases, in: shell)
    #expect(shell.selectedDestination == .phrases)
    #expect(selection.current == .phrases)
  }

  @Test func clearingTheListSelectionIsIgnored() {
    let shell = FakeShellViewModel(selectedDestination: .history)
    let selection = ShellSelection(shell: shell)
    selection.optionalBinding(for: shell).wrappedValue = nil
    #expect(selection.current == .history)
    #expect(shell.selectedDestination == .history)
  }

  @Test func destinationRejectedByTheShellKeepsTheShellValue() {
    let shell = LimitedShell()
    let selection = ShellSelection(shell: shell)
    selection.optionalBinding(for: shell).wrappedValue = .history
    #expect(selection.current == .communicate)
    #expect(shell.selectedDestination == .communicate)
    selection.optionalBinding(for: shell).wrappedValue = .settings
    #expect(selection.current == .settings)
  }

  @Test func syncAdoptsChangesMadeOnTheShell() {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    selection.select(.settings, in: shell)
    shell.goHome()
    #expect(selection.current == .settings, "not observed until sync")
    selection.sync(with: shell)
    #expect(selection.current == .communicate)
  }

  @Test func replacingTheShellRedirectsWritesToTheNewShell() {
    let oldShell = FakeShellViewModel()
    let newShell = FakeShellViewModel(selectedDestination: .history)
    let selection = ShellSelection(shell: oldShell)
    selection.select(.phrases, in: oldShell)

    // The view passes its current shell on every call; after replacement that
    // is `newShell`. Nothing may reach `oldShell` any more.
    selection.sync(with: newShell)
    #expect(selection.current == .history)
    let oldHistory = oldShell.selectionHistory
    selection.optionalBinding(for: newShell).wrappedValue = .settings
    selection.select(.personalize, in: newShell)
    #expect(newShell.selectedDestination == .personalize)
    #expect(newShell.selectionHistory == [.settings, .personalize])
    #expect(oldShell.selectionHistory == oldHistory)
    #expect(oldShell.selectedDestination == .phrases)
  }

  @Test func bindingFollowsTheShellItIsCreatedFor() {
    let first = FakeShellViewModel()
    let second = FakeShellViewModel()
    let selection = ShellSelection(shell: first)
    let binding = selection.optionalBinding(for: second)
    binding.wrappedValue = .settings
    #expect(second.selectedDestination == .settings)
    #expect(first.selectedDestination == .communicate)
  }
}

@Suite("ShellBottomBar")
struct ShellBottomBarTests {
  @Test func barNeverTakesMoreThanTheFractionOfTheWindow() {
    #expect(ShellBottomBar.maxHeightFraction > 0)
    #expect(ShellBottomBar.maxHeightFraction <= 0.5)
    #expect(ShellBottomBar.maxHeightFraction == 0.4)
    #expect(abs(ShellBottomBar.maxHeight(containerHeight: 600) - 240) < 0.001)
  }

  @Test func shortAndInvalidWindowsGiveSmallNonNegativeHeights() {
    #expect(ShellBottomBar.maxHeight(containerHeight: 0) == 0)
    #expect(ShellBottomBar.maxHeight(containerHeight: -10) == 0)
    #expect(
      ShellBottomBar.maxHeight(containerHeight: 300)
        < ShellBottomBar.maxHeight(containerHeight: 600))
  }
}
