import SwiftUI

extension View {
  /// Applies a type token. Scales with Dynamic Type.
  public func vocalisFont(_ token: VocalisTypography) -> some View {
    modifier(VocalisFontModifier(token: token))
  }

  /// Applies a semantic foreground color.
  public func vocalisForeground(_ role: VocalisColor) -> some View {
    foregroundStyle(role.color)
  }

  /// Fills the view background with a semantic color.
  public func vocalisBackground(_ role: VocalisColor) -> some View {
    background(role.color)
  }

  /// Pads all edges with a spacing token.
  public func vocalisPadding(_ spacing: CGFloat = VocalisSpacing.m) -> some View {
    padding(spacing)
  }

  /// Ensures at least the minimum touch target size, or the primary size, and
  /// makes the whole expanded frame hittable. Content can still grow beyond
  /// the minimum at large text sizes.
  ///
  /// Apply it inside the label of a `Button`, `Toggle`, or other control, on
  /// the label content before any background or border, so the control's tap
  /// area covers the padded frame and not only the glyphs:
  ///
  ///     Button(action: save) {
  ///       Text("Save").vocalisTouchTarget(primary: true)
  ///     }
  ///
  /// Applied outside a control it only changes layout. It adds no tap handling.
  public func vocalisTouchTarget(primary: Bool = false) -> some View {
    let side = primary ? VocalisTouchTarget.primary : VocalisTouchTarget.minimum
    return
      frame(minWidth: side, minHeight: side)
      .contentShape(Rectangle())
  }

  /// Clips to a rounded rectangle of a radius token.
  public func vocalisCornerRadius(_ radius: CGFloat = VocalisRadius.medium) -> some View {
    clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
  }
}

private struct VocalisFontModifier: ViewModifier {
  let token: VocalisTypography

  /// ``VocalisTypography/display`` follows Dynamic Type through this value.
  @ScaledMetric(relativeTo: .largeTitle) private var displaySize =
    VocalisTypography.display.basePointSize

  func body(content: Content) -> some View {
    content.font(
      token == .display
        ? Font.system(size: displaySize, weight: token.weight)
        : token.font)
  }
}
