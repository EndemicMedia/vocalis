import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Interim root view of every destination until the `VocalisFeatures`
/// placeholders land (V1-T07).
///
/// Shows the localized screen title and placeholder text. It also keeps the V0
/// placeholder identifiers and the test mode marker that E2E-00 waits on.
/// Layout follows the design tokens: text wraps at every Dynamic Type size,
/// and the scroll view keeps it readable in short or narrow windows.
struct ShellPlaceholderScreen: View {
  let destination: AppDestination
  var isTestMode = false
  var strings: ShellStrings = .current

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        Text(ShellBrand.appName)
          .vocalisFont(.headline)
          .vocalisForeground(.textSecondary)
          .accessibilityIdentifier(ShellAccessibilityID.placeholderTitle)

        Text(strings.placeholderBody(for: destination))
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)

        Text(strings.string(ShellStringKey.comingSoon))
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)

        if isTestMode {
          Text(ShellBrand.testModeMarker)
            .vocalisFont(.callout)
            .vocalisForeground(.textSecondary)
            .accessibilityIdentifier(ShellAccessibilityID.placeholderTestMode)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisPadding(VocalisSpacing.l)
      // A container keeps the child identifiers queryable.
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ShellAccessibilityID.placeholderRoot)
    }
    .vocalisBackground(.background)
    .navigationTitle(strings.screenTitle(for: destination))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(ShellAccessibilityID.screen(destination))
  }
}

#Preview {
  NavigationStack {
    ShellPlaceholderScreen(destination: .communicate, isTestMode: true)
  }
}
