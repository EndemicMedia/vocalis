import SwiftUI

/// Renders every token for preview and visual review. Used by the A4 contrast
/// and Dynamic Type checks. Not used by production screens.
public struct VocalisTokenGallery: View {
  /// Creates the gallery.
  public init() {}

  public var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.l) {
        typographySection
        colorSection
        spacingSection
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
}

#Preview("Default") {
  VocalisTokenGallery()
}

#Preview("Accessibility 5 dark") {
  VocalisTokenGallery()
    .dynamicTypeSize(.accessibility5)
    .preferredColorScheme(.dark)
}
