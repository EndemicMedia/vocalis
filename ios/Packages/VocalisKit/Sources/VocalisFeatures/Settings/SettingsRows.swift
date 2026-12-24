import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// A radio row: title, optional sentence, and a mark that does not rely on
/// colour. Also the large answer buttons of first run.
struct SettingsChoiceRow: View {
  let title: String
  var detail: String?
  let isSelected: Bool
  let identifier: String
  var minimumHeight = VocalisTouchTarget.primary
  let action: @MainActor () -> Void

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.large)
    Button(action: action) {
      HStack(alignment: .center, spacing: VocalisSpacing.s) {
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
          .vocalisFont(.title)
          .vocalisForeground(isSelected ? .primary : .textSecondary)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          Text(verbatim: title)
            .vocalisFont(.bodyEmphasized)
            .vocalisForeground(.textPrimary)
          if let detail {
            Text(verbatim: detail)
              .vocalisFont(.callout)
              .vocalisForeground(.textSecondary)
          }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      .vocalisPadding(VocalisSpacing.s)
      .frame(maxWidth: .infinity, minHeight: minimumHeight, alignment: .leading)
      .contentShape(shape)
      .overlay {
        shape.strokeBorder(
          isSelected ? VocalisColor.primary.color : VocalisColor.border.color,
          lineWidth: isSelected ? VocalisBorderWidth.strong : VocalisBorderWidth.standard)
      }
    }
    .buttonStyle(.plain)
    .vocalisFocusRing(in: shape)
    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    .accessibilityIdentifier(identifier)
  }
}

/// A titled card of a settings section.
struct SettingsCard<Content: View>: View {
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: title)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)
        .accessibilityAddTraits(.isHeader)
      content
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius(VocalisRadius.card)
  }
}
