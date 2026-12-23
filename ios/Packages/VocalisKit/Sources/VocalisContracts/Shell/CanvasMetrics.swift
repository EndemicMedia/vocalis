/// Layout of the one canvas (`20-ui-specification.md`, section 5). Computed
/// from the window and the text size; no view decides this on its own.
public enum CanvasLayout: Sendable, Equatable, CaseIterable {
  /// Width of 1000 or more at standard text sizes.
  case wide
  /// Width from 600 to 999 at standard text sizes.
  case medium
  /// Compact size class, or narrower than 600.
  case compact
  /// Accessibility text sizes in a tall or narrow window.
  case largeTall
  /// Accessibility text sizes in a short landscape window.
  case largeShort
}

/// The layout policy, pure so it is testable without SwiftUI.
public struct CanvasMetrics: Sendable, Equatable {
  /// Narrowest window that keeps the rail.
  public static let railMinimumWidth = 600.0

  /// Narrowest window that is wide.
  public static let wideMinimumWidth = 1000.0

  /// A window shorter than this many lines of body text is short.
  public static let shortLineCount = 28.0

  /// Share of the window height the bottom switcher may use before it scrolls.
  public static let bottomSwitcherHeightFraction = 0.4

  /// Tallest bottom switcher in a window of `height`.
  public static func bottomSwitcherMaximumHeight(height: Double) -> Double {
    max(0, height) * bottomSwitcherHeightFraction
  }

  public let layout: CanvasLayout

  /// Whether the window holds fewer than ``shortLineCount`` lines of body
  /// text.
  public let isShort: Bool

  /// - Parameters:
  ///   - width: Width of the canvas in points.
  ///   - height: Height of the canvas in points, keyboard not subtracted.
  ///   - isCompactWidth: Whether the horizontal size class is compact.
  ///   - isAccessibilitySize: Whether the text size is an accessibility size.
  ///   - bodyLineHeight: Height of one line of body text at that size.
  public init(
    width: Double,
    height: Double,
    isCompactWidth: Bool,
    isAccessibilitySize: Bool,
    bodyLineHeight: Double
  ) {
    let isShort = height < Self.shortLineCount * bodyLineHeight
    self.isShort = isShort
    let isNarrow = isCompactWidth || width < Self.railMinimumWidth
    if isAccessibilitySize {
      // The side column is for landscape only: a portrait or narrow window
      // has more height to give than width (section 4.2).
      layout = isShort && !isNarrow && width > height ? .largeShort : .largeTall
    } else if isNarrow {
      layout = .compact
    } else {
      layout = width >= Self.wideMinimumWidth ? .wide : .medium
    }
  }
}

/// Keyboard shortcuts the shell owns (section 9.3), each with Command.
/// Screens declare their own.
public enum CanvasShortcut: Sendable, CaseIterable {
  case talk, phrases, history, settings, urgent

  /// Key pressed together with Command.
  public var key: Character {
    switch self {
    case .talk: "1"
    case .phrases: "2"
    case .history: "3"
    case .settings: "4"
    case .urgent: "u"
    }
  }

  /// Place the shortcut opens, or `nil` for Urgent.
  public var destination: AppDestination? {
    switch self {
    case .talk: .communicate
    case .phrases: .phrases
    case .history: .history
    case .settings: .settings
    case .urgent: nil
    }
  }
}
