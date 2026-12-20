import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Banner for one shell status message: icon, severity label, text, and
/// optional Retry and Dismiss buttons.
///
/// Stateless. It knows nothing about presenters or services, so previews and
/// tests can drive it with plain values. Shell code usually uses
/// ``StatusBannerHost``.
public struct StatusBanner: View {
  private let content: StatusBannerContent
  private let onDismiss: () -> Void
  private let onRetry: () -> Void

  /// Creates a banner.
  public init(
    content: StatusBannerContent,
    onDismiss: @escaping () -> Void,
    onRetry: @escaping () -> Void
  ) {
    self.content = content
    self.onDismiss = onDismiss
    self.onRetry = onRetry
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      HStack(alignment: .firstTextBaseline, spacing: VocalisSpacing.s) {
        Image(systemName: content.symbolName)
          .vocalisFont(.headline)
          .vocalisForeground(content.color)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          Text(verbatim: content.severityLabel)
            .vocalisFont(.headline)
            .vocalisForeground(content.color)
          Text(verbatim: content.text)
            .vocalisFont(.body)
            .vocalisForeground(.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(content.accessibilityLabel)
        .accessibilityIdentifier(StatusBannerIdentifier.message)
      }
      HStack(spacing: VocalisSpacing.s) {
        if content.showsRetry {
          actionButton(
            title: content.retryLabel, hint: content.retryHint,
            identifier: StatusBannerIdentifier.retry, action: onRetry)
        }
        actionButton(
          title: content.dismissLabel, hint: content.dismissHint,
          identifier: StatusBannerIdentifier.dismiss, action: onDismiss)
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .overlay(
      RoundedRectangle(cornerRadius: VocalisRadius.large, style: .continuous)
        .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
    )
    .vocalisCornerRadius(VocalisRadius.large)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(StatusBannerIdentifier.banner)
  }

  private func actionButton(
    title: String, hint: String, identifier: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Text(verbatim: title)
        .vocalisFont(.bodyEmphasized)
        .vocalisForeground(.textPrimary)
        .vocalisPadding(VocalisSpacing.xs)
        .vocalisTouchTarget()
    }
    .buttonStyle(.plain)
    .overlay(
      RoundedRectangle(cornerRadius: VocalisRadius.medium, style: .continuous)
        .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
    )
    .accessibilityHint(hint)
    .accessibilityIdentifier(identifier)
  }
}

/// Shows the banner for the current message of a ``StatusPresenter``.
///
/// Place it once near the top of the shell content. It hides when there is no
/// message, wires Dismiss to ``StatusPresenter/dismiss()`` and Retry to
/// ``StatusPresenter/retry()``, and posts a VoiceOver announcement whenever a
/// new message appears. Appearance animates only with Reduce Motion off, and
/// the message never depends on the animation.
///
/// It reads the presenter through the protocol. The presenter should be
/// `@Observable` so changes refresh the view.
public struct StatusBannerHost: View {
  private let presenter: any StatusPresenter
  private let strings: ShellStrings

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the host.
  public init(presenter: any StatusPresenter, strings: ShellStrings = .current) {
    self.presenter = presenter
    self.strings = strings
  }

  public var body: some View {
    let content = presenter.currentMessage.map {
      StatusBannerContent(message: $0, canRetry: presenter.canRetry, strings: strings)
    }
    ZStack {
      if let content {
        StatusBanner(
          content: content,
          onDismiss: { presenter.dismiss() },
          onRetry: { presenter.retry() }
        )
        .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .top)))
      }
    }
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: content?.messageID)
    .onChange(of: content?.messageID, initial: true) {
      if let content {
        AccessibilityNotification.Announcement(content.announcement).post()
      }
    }
  }
}

#Preview("All severities") {
  VStack(spacing: VocalisSpacing.m) {
    ForEach(StatusSeverity.allCases, id: \.rawValue) { severity in
      StatusBanner(
        content: StatusBannerContent(
          message: StatusMessage(
            severity: severity, messageKey: "shell.status.generic.\(severity.rawValue)"),
          canRetry: severity == .error),
        onDismiss: {}, onRetry: {})
    }
  }
  .vocalisPadding()
  .vocalisBackground(.background)
}

#Preview("Accessibility 5 dark") {
  StatusBanner(
    content: StatusBannerContent(
      message: StatusMessage(severity: .error, messageKey: "shell.status.generic.error"),
      canRetry: true),
    onDismiss: {}, onRetry: {}
  )
  .vocalisPadding()
  .vocalisBackground(.background)
  .dynamicTypeSize(.accessibility5)
  .preferredColorScheme(.dark)
}
