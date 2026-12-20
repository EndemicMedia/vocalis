import Observation
import VocalisContracts

/// The app's shell state: which destination is on screen and where shell-level
/// status goes.
///
/// One instance per window, owned by `ContentView` and passed to the view tree
/// as `any ShellViewModel`. It is the same in live and test mode, so UI tests
/// drive the real shell. It keeps the protocol defaults for ``destinations``,
/// ``select(_:)`` and ``goHome()``, so the frozen contract behavior applies
/// unchanged.
///
/// `@Observable` makes SwiftUI track reads made through the existential: the
/// tab binding in `VocalisShellView` re-renders when ``selectedDestination``
/// changes, whoever changes it.
@Observable
@MainActor
final class AppShellModel: ShellViewModel {
  /// Destination on screen now. Views change it through ``select(_:)``.
  var selectedDestination: AppDestination

  /// Shell-level status and error display.
  let statusPresenter: any StatusPresenter

  /// Creates the shell at `selectedDestination`, which defaults to
  /// ``AppDestination/home``.
  init(
    selectedDestination: AppDestination = .home,
    statusPresenter: any StatusPresenter = AppStatusPresenter()
  ) {
    self.selectedDestination = selectedDestination
    self.statusPresenter = statusPresenter
  }
}
