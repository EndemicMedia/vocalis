import Observation
import SwiftUI
import VocalisContracts

/// Selection state behind the navigation layouts.
///
/// Mirrors ``ShellViewModel/selectedDestination`` so the layouts also update
/// for shells that are not observable. It does not keep a reference to a
/// shell: every write names the shell it goes to, and the view passes its
/// current shell each time. Replacing the injected shell therefore cannot
/// leave navigation writing to the old model; ``sync(with:)`` adopts the new
/// shell's destination.
///
/// Every change a layout makes (the sidebar through
/// ``optionalBinding(for:)``, the bottom bar through ``select(_:in:)``) goes
/// through ``select(_:in:)``, so the shell stays the authority: it may reject
/// a destination, and the mirror then keeps the shell's value.
@MainActor
@Observable
final class ShellSelection {
  /// Destination the layouts show.
  private(set) var current: AppDestination

  /// Starts at the destination `shell` shows now.
  init(shell: any ShellViewModel) {
    self.current = shell.selectedDestination
  }

  /// Asks `shell` to show `destination`, then adopts the shell's answer.
  func select(_ destination: AppDestination, in shell: any ShellViewModel) {
    shell.select(destination)
    current = shell.selectedDestination
  }

  /// Adopts the destination of `shell` after it changed elsewhere, for example
  /// through ``ShellViewModel/goHome()``, or after the shell was replaced.
  func sync(with shell: any ShellViewModel) {
    current = shell.selectedDestination
  }

  /// Binding for the sidebar's `List(selection:)`, which allows no selection.
  /// The list writes to it when the user activates a row; the write goes to
  /// `shell`. Clearing the selection is ignored, so a destination always stays
  /// shown.
  func optionalBinding(for shell: any ShellViewModel) -> Binding<AppDestination?> {
    Binding(
      get: { self.current },
      set: { destination in
        if let destination {
          self.select(destination, in: shell)
        }
      }
    )
  }
}
