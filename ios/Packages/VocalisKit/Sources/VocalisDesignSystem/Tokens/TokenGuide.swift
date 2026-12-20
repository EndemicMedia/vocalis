/// Entry point and usage note for Vocalis design tokens (V1-T04).
///
/// Rules for every view in `VocalisFeatures` and the app shell:
///
/// 1. **Tokens only.** No literal point sizes, paddings, corner radii, hex
///    colors, or `Font.system(size:)` in UI code. Use ``VocalisSpacing``,
///    ``VocalisRadius``, ``VocalisTypography``, ``VocalisColor``, and
///    ``VocalisTouchTarget``, or the view modifiers in `View+Tokens.swift`.
/// 2. **Typography is relative.** Every ``VocalisTypography`` token maps to a
///    SwiftUI text style, so it follows Dynamic Type up to the accessibility
///    sizes. Never cap the size or truncate primary text. Prefer layouts that
///    wrap or stack at large sizes.
/// 3. **Color is semantic.** Pick a color by role (`textPrimary`, `surface`,
///    `error`), not by hue. Each role has light, dark, and increased-contrast
///    variants and resolves automatically from the environment.
/// 4. **Color is never the only signal.** Status colors always accompany an
///    icon and text (`VocalisStatusStyle`, NFR-036, FR-096).
/// 5. **Foreground/background pairs.** Only combinations listed in
///    ``VocalisColorPair/audited`` are contrast-checked by unit tests. Add a
///    pair there before using a new combination.
/// 6. **Touch targets.** Interactive controls are at least
///    ``VocalisTouchTarget/minimum`` points, primary actions
///    ``VocalisTouchTarget/primary``. Apply `vocalisTouchTarget` inside the
///    control's label so the whole frame is tappable.
/// 7. **Spacing** uses a 4 pt grid. Prefer the named steps over arithmetic.
///
/// Previews: `VocalisTokenGallery` renders every token and is used by the
/// preview macro at default and accessibility Dynamic Type sizes.
public enum VocalisDesignTokens {
  /// Token set version. Bump when a token is renamed or removed.
  public static let version = 1
}
