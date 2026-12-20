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
    let binding = selection.optionalBinding
    binding.wrappedValue = destination
    #expect(shell.selectedDestination == destination)
    #expect(selection.current == destination)
    #expect(binding.wrappedValue == destination)
  }

  @Test func visitingEveryDestinationThroughTheBindingThenReturningHome() {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    let binding = selection.optionalBinding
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
    selection.select(.phrases)
    #expect(shell.selectedDestination == .phrases)
    #expect(selection.current == .phrases)
  }

  @Test func clearingTheListSelectionIsIgnored() {
    let shell = FakeShellViewModel(selectedDestination: .history)
    let selection = ShellSelection(shell: shell)
    selection.optionalBinding.wrappedValue = nil
    #expect(selection.current == .history)
    #expect(shell.selectedDestination == .history)
  }

  @Test func destinationRejectedByTheShellKeepsTheShellValue() {
    let shell = LimitedShell()
    let selection = ShellSelection(shell: shell)
    selection.optionalBinding.wrappedValue = .history
    #expect(selection.current == .communicate)
    #expect(shell.selectedDestination == .communicate)
    selection.optionalBinding.wrappedValue = .settings
    #expect(selection.current == .settings)
  }

  @Test func syncAdoptsChangesMadeOnTheShell() {
    let shell = FakeShellViewModel()
    let selection = ShellSelection(shell: shell)
    selection.select(.settings)
    shell.goHome()
    #expect(selection.current == .settings, "not observed until sync")
    selection.sync()
    #expect(selection.current == .communicate)
  }
}
