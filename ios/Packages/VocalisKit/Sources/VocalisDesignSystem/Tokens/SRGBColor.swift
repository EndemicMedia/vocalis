import Foundation

/// An sRGB color with components from 0 to 1.
///
/// Pure value type so that palette values and contrast ratios can be unit
/// tested on the Mac host without UIKit or AppKit.
public struct SRGBColor: Sendable, Equatable, Hashable {
  /// Red component, 0 to 1.
  public let red: Double

  /// Green component, 0 to 1.
  public let green: Double

  /// Blue component, 0 to 1.
  public let blue: Double

  /// Creates a color from 0 to 1 components.
  public init(red: Double, green: Double, blue: Double) {
    self.red = red
    self.green = green
    self.blue = blue
  }

  /// Creates a color from a 24-bit `0xRRGGBB` value.
  public init(hex: UInt32) {
    self.init(
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255
    )
  }

  /// WCAG 2.x relative luminance.
  public var relativeLuminance: Double {
    func linear(_ component: Double) -> Double {
      component <= 0.03928 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
  }

  /// WCAG 2.x contrast ratio between two colors, from 1 to 21.
  public static func contrastRatio(_ first: SRGBColor, _ second: SRGBColor) -> Double {
    let lighter = max(first.relativeLuminance, second.relativeLuminance)
    let darker = min(first.relativeLuminance, second.relativeLuminance)
    return (lighter + 0.05) / (darker + 0.05)
  }
}
