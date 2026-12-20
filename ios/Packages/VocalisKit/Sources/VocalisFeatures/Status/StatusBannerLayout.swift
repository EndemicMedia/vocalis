import SwiftUI

/// Layout rules of the status banner.
///
/// At accessibility text sizes the action buttons always stack vertically
/// under the message, so neither title truncates and both keep a full-width
/// hit area. At other sizes the buttons sit side by side while they fit and
/// stack when the width is too narrow (compact windows).
public enum StatusBannerLayout {
  /// Axis of the Retry and Dismiss buttons that is always used, or
  /// `.horizontal` when the buttons may share a row if they fit.
  public static func actionsAxis(isAccessibilitySize: Bool) -> Axis {
    isAccessibilitySize ? .vertical : .horizontal
  }
}
