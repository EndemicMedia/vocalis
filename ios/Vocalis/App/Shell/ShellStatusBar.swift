import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Interim shell status banner until `StatusBanner` lands in
/// `VocalisDesignSystem` (V1-T08).
///
/// Pairs the severity color with its icon and a text label, never color alone
/// (FR-096). Dismiss and Retry call the presenter. Retry shows only when the
/// message offers it. At accessibility text sizes the buttons move below the
/// text so nothing truncates.
struct ShellStatusBar: View {
  let presenter: any StatusPresenter
  var strings: ShellStrings = .current

  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    if let message = presenter.currentMessage {
      let style = VocalisStatusStyle.style(for: message.severity)
      let layout =
        dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
        : AnyLayout(HStackLayout(alignment: .center, spacing: VocalisSpacing.m))

      layout {
        HStack(alignment: .firstTextBaseline, spacing: VocalisSpacing.s) {
          Image(systemName: style.symbolName)
            .vocalisFont(.headline)
            .vocalisForeground(style.color)
            .accessibilityHidden(true)

          VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
            Text(strings.severityLabel(for: message.severity))
              .vocalisFont(.headline)
              .vocalisForeground(style.color)
            Text(strings.message(for: message))
              .vocalisFont(.body)
              .vocalisForeground(.textPrimary)
          }
          .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        HStack(spacing: VocalisSpacing.s) {
          if presenter.canRetry {
            actionButton(
              ShellStringKey.retryAction,
              hint: ShellStringKey.retryHint,
              identifier: ShellAccessibilityID.statusRetry
            ) {
              presenter.retry()
            }
          }
          actionButton(
            ShellStringKey.dismissAction,
            hint: ShellStringKey.dismissHint,
            identifier: ShellAccessibilityID.statusDismiss
          ) {
            presenter.dismiss()
          }
        }
      }
      .vocalisPadding()
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisBackground(.surface)
      .overlay(alignment: .bottom) {
        Rectangle()
          .fill(.vocalis(.border))
          .frame(height: VocalisBorderWidth.standard)
          .accessibilityHidden(true)
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ShellAccessibilityID.statusBanner)
    }
  }

  private func actionButton(
    _ titleKey: String,
    hint hintKey: String,
    identifier: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Text(strings.string(titleKey))
        .vocalisFont(.bodyEmphasized)
        .vocalisForeground(.onSecondary)
        .padding(.horizontal, VocalisSpacing.m)
        .vocalisTouchTarget()
        .vocalisBackground(.secondary)
        .vocalisCornerRadius(VocalisRadius.medium)
        .overlay {
          RoundedRectangle(cornerRadius: VocalisRadius.medium, style: .continuous)
            .stroke(.vocalis(.border), lineWidth: VocalisBorderWidth.standard)
        }
    }
    .buttonStyle(.plain)
    .accessibilityHint(strings.string(hintKey))
    .accessibilityIdentifier(identifier)
  }
}
