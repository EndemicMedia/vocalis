import CoreGraphics

/// Spacing scale on a 4 pt grid. Use these for padding, stack spacing, and
/// gaps. Generous spacing is a cognitive-accessibility goal (NFR-033).
public enum VocalisSpacing {
  /// 4 pt.
  public static let xxs: CGFloat = 4

  /// 8 pt.
  public static let xs: CGFloat = 8

  /// 12 pt.
  public static let s: CGFloat = 12

  /// 16 pt.
  public static let m: CGFloat = 16

  /// 24 pt.
  public static let l: CGFloat = 24

  /// 32 pt.
  public static let xl: CGFloat = 32

  /// 48 pt.
  public static let xxl: CGFloat = 48

  /// All steps in ascending order.
  public static let scale: [CGFloat] = [xxs, xs, s, m, l, xl, xxl]
}

/// Corner radius scale.
public enum VocalisRadius {
  /// 8 pt. Small controls and chips.
  public static let small: CGFloat = 8

  /// 12 pt. Buttons and fields.
  public static let medium: CGFloat = 12

  /// 20 pt. Cards and banners.
  public static let large: CGFloat = 20

  /// 14 pt. The status frame.
  public static let status: CGFloat = 14

  /// 24 pt. Cards, tiles and the selected list row.
  public static let card: CGFloat = 24

  /// 32 pt. Panels and the Urgent board.
  public static let panel: CGFloat = 32

  /// All steps in ascending order.
  public static let scale: [CGFloat] = [small, medium, status, large, card, panel]
}

/// Border widths.
public enum VocalisBorderWidth {
  /// 1 pt. Default outline.
  public static let standard: CGFloat = 1

  /// 2 pt. Focus ring and increased-contrast outline.
  public static let strong: CGFloat = 2
}

/// Minimum interactive sizes (`06-ux-accessibility.md`, motor accessibility).
public enum VocalisTouchTarget {
  /// 44 pt. Minimum for every interactive control.
  public static let minimum: CGFloat = 44

  /// 56 pt. Minimum for primary actions.
  public static let primary: CGFloat = 56

  /// 72 pt. Talk and Stop.
  public static let talk: CGFloat = 72

  /// 76 pt. A place in the switcher.
  public static let place: CGFloat = 76

  /// 84 pt. Urgent beside the rail.
  public static let urgent: CGFloat = 84

  /// 92 pt. Width of the rail of the place switcher.
  public static let rail: CGFloat = 92
}

/// Width of the navigation sidebar on regular-width screens.
///
/// The ideal width scales with Dynamic Type (use `@ScaledMetric`) and is
/// clamped between ``minimum`` and ``maximum`` so titles wrap at word
/// boundaries at large text sizes without crowding out the content.
public enum VocalisSidebarWidth {
  /// 280 pt.
  public static let minimum: CGFloat = 280

  /// 320 pt at the default text size.
  public static let ideal: CGFloat = 320

  /// 520 pt.
  public static let maximum: CGFloat = 520
}

/// Width of reading content (`06-ux-accessibility.md`). Text columns stop at
/// this width on wide windows so lines stay readable.
///
/// The width scales with Dynamic Type (use `@ScaledMetric`), so a larger text
/// size does not shorten the line in characters. It never exceeds the window:
/// views combine it with `maxWidth` limits, not fixed widths.
public enum VocalisContentWidth {
  /// 640 pt at the default text size.
  public static let readable: CGFloat = 640
}
