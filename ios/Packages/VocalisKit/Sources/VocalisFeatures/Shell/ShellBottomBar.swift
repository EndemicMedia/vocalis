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
/// move to a two-column grid so titles stay fully visible. The bar never
/// takes more than ``maxHeightFraction`` of the window height: when its
/// content is taller (for example five items at Accessibility 5 in a short
/// window) it scrolls, so the content area stays usable and no item is
/// clipped.
struct ShellBottomBar: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  let items: [ShellNavigationItem]
  let selected: AppDestination
  let label: String
  let maxHeight: CGFloat
  let onSelect: (AppDestination) -> Void

  /// Share of the window height the bar may use.
  static let maxHeightFraction: CGFloat = 0.4

  /// Largest bar height for a window (container) of `containerHeight`.
  static func maxHeight(containerHeight: CGFloat) -> CGFloat {
    max(0, containerHeight) * maxHeightFraction
  }

  var body: some View {
    ViewThatFits(in: .vertical) {
      layout
      ScrollView {
        layout
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .vocalisPadding(VocalisSpacing.xs)
    .frame(maxHeight: maxHeight)
    .vocalisBackground(.surface)
    .overlay(alignment: .top) {
      Rectangle()
        .fill(VocalisColor.border.color)
        .frame(height: VocalisBorderWidth.standard)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(verbatim: label))
  }

  @ViewBuilder
  private var layout: some View {
    if dynamicTypeSize.isAccessibilitySize {
      // Not lazy: every button must exist in the accessibility tree, also
      // when the bar scrolls.
      Grid(horizontalSpacing: VocalisSpacing.xs, verticalSpacing: VocalisSpacing.xs) {
        ForEach(rows.indices, id: \.self) { index in
          GridRow {
            ForEach(rows[index]) { item in
              button(for: item)
            }
          }
        }
      }
    } else {
      HStack(spacing: VocalisSpacing.xs) {
        ForEach(items) { item in
          button(for: item)
        }
      }
    }
  }

  /// Items in rows of two for the accessibility layout.
  private var rows: [[ShellNavigationItem]] {
    stride(from: 0, to: items.count, by: 2).map { start in
      Array(items[start..<min(start + 2, items.count)])
    }
  }

  private func button(for item: ShellNavigationItem) -> some View {
    let isSelected = item.destination == selected
    return Button {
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
