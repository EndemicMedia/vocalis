import Observation
import SwiftUI
import VocalisContracts

/// Selection state behind the navigation layouts.
///
/// Mirrors ``ShellViewModel/selectedDestination`` so the layouts also update
/// for shells that are not observable; observable shells are synced through
/// ``sync()``. Every change a layout makes (the sidebar through
/// ``optionalBinding``, the bottom bar through ``select(_:)``) goes through ``select(_:)``, so the
/// shell stays the authority: it may reject a destination, and the mirror then
/// keeps the shell's value.
@MainActor
@Observable
final class ShellSelection {
  private let shell: any ShellViewModel

  /// Destination the layouts show.
  private(set) var current: AppDestination

  init(shell: any ShellViewModel) {
    self.shell = shell
    self.current = shell.selectedDestination
  }

  /// Asks the shell to show `destination`, then adopts the shell's answer.
  func select(_ destination: AppDestination) {
    shell.select(destination)
    current = shell.selectedDestination
  }

  /// Adopts the shell's current destination after it changed elsewhere, for
  /// example through ``ShellViewModel/goHome()``.
  func sync() {
    current = shell.selectedDestination
  }

  /// Binding for the sidebar's `List(selection:)`, which allows no selection.
  /// The list writes to it when the user activates a row. Clearing the
  /// selection is ignored, so a destination always stays shown.
  var optionalBinding: Binding<AppDestination?> {
    Binding(
      get: { self.current },
      set: { destination in
        if let destination {
          self.select(destination)
        }
      }
    )
  }
}
