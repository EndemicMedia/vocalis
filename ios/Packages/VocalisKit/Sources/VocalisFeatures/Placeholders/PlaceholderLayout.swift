import SwiftUI

/// Layout rules of the placeholder screens, kept apart from the view so they
/// are testable.
enum PlaceholderLayout {
  /// Whether the screen repeats its title as a wrapping heading in the
  /// content.
  ///
  /// The large navigation title is one line and truncates when the text is
  /// large for the width. The longest titles are about 12 characters (for
  /// example "Personalizar"); at 34 pt bold that is roughly 240 pt, and the
  /// system text scale multiplies it (about 1.24 at xxLarge, 1.35 at xxxLarge,
  /// 1.6 and more at accessibility sizes). So:
  /// - Accessibility sizes: always, at any width. A detail column next to the
  ///   sidebar is only about 400 pt wide.
  /// - Compact width (narrow Stage Manager or Split View window, 320 to
  ///   375 pt wide): from xxLarge up, where the title no longer fits the
  ///   width minus padding.
  ///
  /// At other sizes the navigation title is enough and a repeat would only add
  /// noise. Measured on an iPad simulator, a 375 pt compact window at
  /// Accessibility XXXL shows the heading wrapped inside the content.
  static func showsContentHeading(
    horizontalSizeClass: UserInterfaceSizeClass?, dynamicTypeSize: DynamicTypeSize
  ) -> Bool {
    if dynamicTypeSize.isAccessibilitySize {
      return true
    }
    return horizontalSizeClass == .compact && dynamicTypeSize >= .xxLarge
  }
}
