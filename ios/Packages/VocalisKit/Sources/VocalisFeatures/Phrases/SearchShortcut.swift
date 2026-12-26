import SwiftUI
import VocalisDesignSystem

extension View {
  /// Command-F (section 9.3): runs `focus` while this view is on screen and
  /// enabled. `title` is what the Command key overlay shows.
  func searchShortcut(_ title: String, focus: @escaping @MainActor () -> Void) -> some View {
    background {
      Button(title, action: focus)
        .keyboardShortcut("f", modifiers: .command)
        .opacity(0)
        .accessibilityHidden(true)
    }
  }
}

extension Text {
  /// A search field's placeholder. The system's color fails the contrast audit.
  static func searchPrompt(_ label: String) -> Text {
    Text(verbatim: label).foregroundStyle(VocalisColor.textSecondary.color)
  }
}
