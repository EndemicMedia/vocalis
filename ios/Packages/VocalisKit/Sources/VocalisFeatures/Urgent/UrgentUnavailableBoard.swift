import SwiftUI
import VocalisDesignSystem

/// The Urgent stage of a host that wired no speech or phrases, such as a
/// preview: it only says so and closes.
public struct UrgentUnavailableBoard: View {
  private let strings: UrgentStrings
  private let onClose: @MainActor () -> Void

  public init(
    strings: UrgentStrings = UrgentStrings(), onClose: @escaping @MainActor () -> Void
  ) {
    self.strings = strings
    self.onClose = onClose
  }

  public var body: some View {
    VStack(spacing: VocalisSpacing.m) {
      Text(verbatim: strings.loadError)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
      VocalisButton(.outline, size: .large, action: onClose) {
        Label(strings.close, systemImage: "xmark")
      }
      .keyboardShortcut(.cancelAction)
      .accessibilityIdentifier(UrgentAccessibilityID.close)
    }
    .vocalisPadding(VocalisSpacing.l)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { onClose() }
    .accessibilityIdentifier(UrgentAccessibilityID.board)
  }
}
