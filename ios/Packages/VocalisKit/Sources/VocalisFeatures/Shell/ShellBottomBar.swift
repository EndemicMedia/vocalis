import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Bottom navigation bar of the compact layout: one button per destination.
///
/// Built from plain buttons, not a system tab bar, so each destination has
/// exactly one accessibility element carrying the `tab-<destination>`
/// identifier (the system bottom tab bar does not pass identifiers on).
/// Selection is shown by fill and weight, never by color alone, and exposed
/// to VoiceOver with the selected trait. At accessibility text sizes the items
/// move to a two-column grid so titles stay fully visible.
struct ShellBottomBar: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  let items: [ShellNavigationItem]
  let selected: AppDestination
  let label: String
  let onSelect: (AppDestination) -> Void

  var body: some View {
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        LazyVGrid(columns: columns, spacing: VocalisSpacing.xs) {
          buttons
        }
      } else {
        HStack(spacing: VocalisSpacing.xs) {
          buttons
        }
      }
    }
    .vocalisPadding(VocalisSpacing.xs)
    .vocalisBackground(.surface)
    .overlay(alignment: .top) {
      Rectangle()
        .fill(VocalisColor.border.color)
        .frame(height: VocalisBorderWidth.standard)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(verbatim: label))
  }

  private var columns: [GridItem] {
    [
      GridItem(.flexible(), spacing: VocalisSpacing.xs),
      GridItem(.flexible(), spacing: VocalisSpacing.xs),
    ]
  }

  private var buttons: some View {
    ForEach(items) { item in
      let isSelected = item.destination == selected
      Button {
        onSelect(item.destination)
      } label: {
        VStack(spacing: VocalisSpacing.xxs) {
          Image(systemName: item.systemImage)
            .accessibilityHidden(true)
          Text(verbatim: item.title)
            .vocalisFont(isSelected ? .bodyEmphasized : .callout)
            .multilineTextAlignment(.center)
        }
        .vocalisForeground(isSelected ? .onPrimary : .textPrimary)
        .frame(maxWidth: .infinity)
        .vocalisPadding(VocalisSpacing.xs)
        .vocalisTouchTarget()
        .background(isSelected ? VocalisColor.primary.color : Color.clear)
        .vocalisCornerRadius(VocalisRadius.medium)
      }
      .buttonStyle(.plain)
      .accessibilityLabel(Text(verbatim: item.title))
      .accessibilityHint(Text(verbatim: item.hint))
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
      .accessibilityIdentifier(item.tabIdentifier)
    }
  }
}
