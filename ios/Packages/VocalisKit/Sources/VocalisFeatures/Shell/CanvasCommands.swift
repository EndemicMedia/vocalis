import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// What the focused canvas lets the menu bar and the keyboard do.
public struct CanvasActions {
  let select: @MainActor (AppDestination) -> Void
  let openUrgent: @MainActor () -> Void
}

extension FocusedValues {
  @Entry public var vocalisCanvasActions: CanvasActions? = nil
}

/// The shell's keyboard shortcuts (section 9.3), declared once. They show when
/// Command is held. Add with `.commands { CanvasCommands() }`.
public struct CanvasCommands: Commands {
  @FocusedValue(\.vocalisCanvasActions) private var actions
  @FocusedValue(\.vocalisTalkActions) private var talk

  private let strings: CanvasStrings

  public init(strings: CanvasStrings = CanvasStrings()) {
    self.strings = strings
  }

  public var body: some Commands {
    CommandMenu(strings.string(CanvasStringKey.menuGo)) {
      ForEach(CanvasShortcut.allCases, id: \.self) { shortcut in
        Button(title(of: shortcut)) {
          perform(shortcut)
        }
        .keyboardShortcut(KeyEquivalent(shortcut.key), modifiers: .command)
        .disabled(actions == nil)
      }
    }
    CommandMenu(strings.placeTitle(.communicate)) {
      ForEach(TalkShortcut.allCases, id: \.self) { shortcut in
        Button(shortcut.title(talk?.strings ?? TalkStrings())) {
          talk?.perform(shortcut)
        }
        .keyboardShortcut(shortcut.key, modifiers: shortcut.modifiers)
        .disabled(talk == nil)
      }
    }
  }

  private func title(of shortcut: CanvasShortcut) -> String {
    if let destination = shortcut.destination {
      return strings.placeTitle(destination)
    }
    return strings.string(CanvasStringKey.urgent)
  }

  private func perform(_ shortcut: CanvasShortcut) {
    if let destination = shortcut.destination {
      actions?.select(destination)
    } else {
      actions?.openUrgent()
    }
  }
}
