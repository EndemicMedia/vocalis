/// A foreground/background combination that the design system supports.
///
/// Unit tests check each pair in all four appearances against its minimum
/// contrast ratio (WCAG 2.2 AA; AAA for text under increased contrast).
public struct VocalisColorPair: Sendable, Equatable {
  /// What the pair is used for.
  public enum Usage: Sendable {
    /// Text and meaningful icons. AA needs 4.5:1; increased contrast needs 7:1.
    case text

    /// Non-text UI such as outlines and focus rings. AA needs 3:1; increased
    /// contrast needs 4.5:1.
    case nonText
  }

  /// Foreground role.
  public let foreground: VocalisColor

  /// Background role.
  public let background: VocalisColor

  /// Whether this is text or non-text use.
  public let usage: Usage

  /// Creates a pair.
  public init(foreground: VocalisColor, background: VocalisColor, usage: Usage) {
    self.foreground = foreground
    self.background = background
    self.usage = usage
  }

  /// Minimum contrast ratio required in the given appearance.
  public func minimumRatio(for appearance: ColorAppearance) -> Double {
    switch (usage, appearance.contrast) {
    case (.text, .standard): 4.5
    case (.text, .increased): 7
    case (.nonText, .standard): 3
    case (.nonText, .increased): 4.5
    }
  }

  /// Actual contrast ratio in the given appearance.
  public func ratio(for appearance: ColorAppearance) -> Double {
    SRGBColor.contrastRatio(
      foreground.value(for: appearance),
      background.value(for: appearance)
    )
  }

  /// Whether the pair meets its minimum in the given appearance.
  public func passes(for appearance: ColorAppearance) -> Bool {
    ratio(for: appearance) >= minimumRatio(for: appearance)
  }

  /// Every pair views may use. Add a pair here before using a new combination.
  public static let audited: [VocalisColorPair] = {
    let surfaces: [VocalisColor] = [.background, .surface]
    let textOnSurface: [VocalisColor] = [
      .textPrimary, .textSecondary, .statusInfo, .statusSuccess, .statusWarning, .statusError,
    ]
    let nonTextOnSurface: [VocalisColor] = [.border, .focusRing]
    var pairs: [VocalisColorPair] = []
    for surface in surfaces {
      for foreground in textOnSurface {
        pairs.append(VocalisColorPair(foreground: foreground, background: surface, usage: .text))
      }
      for foreground in nonTextOnSurface {
        pairs.append(
          VocalisColorPair(foreground: foreground, background: surface, usage: .nonText))
      }
    }
    pairs.append(VocalisColorPair(foreground: .onPrimary, background: .primary, usage: .text))
    pairs.append(VocalisColorPair(foreground: .onSecondary, background: .secondary, usage: .text))
    return pairs
  }()
}
