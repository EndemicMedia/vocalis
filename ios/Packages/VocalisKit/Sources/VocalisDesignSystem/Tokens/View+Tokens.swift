import SwiftUI

extension View {
  /// Applies a type token. Scales with Dynamic Type.
  public func vocalisFont(_ token: VocalisTypography) -> some View {
    font(token.font)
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

  /// Ensures at least the minimum touch target size, or the primary size.
  /// Uses minimum height only so wide content can grow at large text sizes.
  public func vocalisTouchTarget(primary: Bool = false) -> some View {
    let side = primary ? VocalisTouchTarget.primary : VocalisTouchTarget.minimum
    return frame(minWidth: side, minHeight: side)
  }

  /// Clips to a rounded rectangle of a radius token.
  public func vocalisCornerRadius(_ radius: CGFloat = VocalisRadius.medium) -> some View {
    clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
  }
}
