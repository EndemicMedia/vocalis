import SwiftUI
import VocalisContracts

/// Renders every token for preview and visual review. Used by the A4 contrast
/// and Dynamic Type checks. Not used by production screens.
public struct VocalisTokenGallery: View {
  @State private var lastActivated = "None"

  /// Creates the gallery.
  public init() {}

  public var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.l) {
        typographySection
        colorSection
        spacingSection
        radiusAndBorderSection
        touchTargetSection
        statusSection
      }
      .vocalisPadding(VocalisSpacing.m)
    }
    .vocalisBackground(.background)
  }

  private var typographySection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Typography").vocalisFont(.title).vocalisForeground(.textPrimary)
      ForEach(VocalisTypography.allCases, id: \.rawValue) { token in
        Text(verbatim: token.rawValue)
          .vocalisFont(token)
          .vocalisForeground(.textPrimary)
      }
    }
  }

  private var colorSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Colors").vocalisFont(.title).vocalisForeground(.textPrimary)
      ForEach(VocalisColor.allCases, id: \.rawValue) { role in
        HStack(spacing: VocalisSpacing.s) {
          RoundedRectangle(cornerRadius: VocalisRadius.small, style: .continuous)
            .fill(role.color)
            .overlay(
              RoundedRectangle(cornerRadius: VocalisRadius.small, style: .continuous)
                .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
            )
            .frame(width: VocalisTouchTarget.minimum, height: VocalisTouchTarget.minimum)
          Text(verbatim: role.rawValue)
            .vocalisFont(.body)
            .vocalisForeground(.textPrimary)
        }
      }
    }
  }

  private var spacingSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Spacing").vocalisFont(.title).vocalisForeground(.textPrimary)
      ForEach(VocalisSpacing.scale, id: \.self) { step in
        HStack(spacing: VocalisSpacing.s) {
          Rectangle()
            .fill(VocalisColor.primary.color)
            .frame(width: step, height: VocalisSpacing.xs)
          Text(verbatim: "\(Int(step)) pt")
            .vocalisFont(.footnote)
            .vocalisForeground(.textSecondary)
        }
      }
    }
  }

  private var radiusAndBorderSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Radius and border").vocalisFont(.title).vocalisForeground(.textPrimary)
      ForEach(VocalisRadius.scale, id: \.self) { radius in
        HStack(spacing: VocalisSpacing.s) {
          RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(VocalisColor.surface.color)
            .overlay(
              RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
            )
            .frame(width: VocalisTouchTarget.primary, height: VocalisTouchTarget.primary)
          Text(verbatim: "Radius \(Int(radius)) pt")
            .vocalisFont(.body)
            .vocalisForeground(.textPrimary)
        }
      }
      HStack(spacing: VocalisSpacing.s) {
        RoundedRectangle(cornerRadius: VocalisRadius.medium, style: .continuous)
          .fill(VocalisColor.surface.color)
          .overlay(
            RoundedRectangle(cornerRadius: VocalisRadius.medium, style: .continuous)
              .stroke(VocalisColor.focusRing.color, lineWidth: VocalisBorderWidth.strong)
          )
          .frame(width: VocalisTouchTarget.primary, height: VocalisTouchTarget.primary)
        Text(verbatim: "Strong border \(Int(VocalisBorderWidth.strong)) pt")
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
      }
    }
  }

  private var touchTargetSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Touch targets").vocalisFont(.title).vocalisForeground(.textPrimary)
      Text(verbatim: "Last activated: \(lastActivated)")
        .vocalisFont(.body).vocalisForeground(.textSecondary)
      Button(action: { lastActivated = "Minimum" }) {
        Text(verbatim: "Minimum \(Int(VocalisTouchTarget.minimum)) pt")
          .vocalisFont(.body)
          .vocalisForeground(.onSecondary)
          .vocalisPadding(VocalisSpacing.xs)
          .vocalisTouchTarget()
          .background(VocalisColor.secondary.color)
          .vocalisCornerRadius(VocalisRadius.medium)
      }
      Button(action: { lastActivated = "Primary" }) {
        Text(verbatim: "Primary \(Int(VocalisTouchTarget.primary)) pt")
          .vocalisFont(.bodyEmphasized)
          .vocalisForeground(.onPrimary)
          .vocalisPadding(VocalisSpacing.xs)
          .vocalisTouchTarget(primary: true)
          .background(VocalisColor.primary.color)
          .vocalisCornerRadius(VocalisRadius.medium)
      }
    }
  }

  private var statusSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "Status").vocalisFont(.title).vocalisForeground(.textPrimary)
      ForEach(StatusSeverity.allCases, id: \.rawValue) { severity in
        let style = VocalisStatusStyle.style(for: severity)
        HStack(spacing: VocalisSpacing.s) {
          Image(systemName: style.symbolName)
            .vocalisForeground(style.color)
            .accessibilityHidden(true)
          Text(verbatim: severity.rawValue)
            .vocalisFont(.body)
            .vocalisForeground(style.color)
        }
        .vocalisPadding(VocalisSpacing.s)
        .background(VocalisColor.surface.color)
        .overlay(
          RoundedRectangle(cornerRadius: VocalisRadius.large, style: .continuous)
            .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
        )
        .vocalisCornerRadius(VocalisRadius.large)
      }
    }
  }
}

#Preview("Default") {
  VocalisTokenGallery()
}

#Preview("Accessibility 5 dark") {
  VocalisTokenGallery()
    .dynamicTypeSize(.accessibility5)
    .preferredColorScheme(.dark)
}
