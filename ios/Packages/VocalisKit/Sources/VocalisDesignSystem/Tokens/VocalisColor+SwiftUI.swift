import SwiftUI

#if canImport(UIKit)
  import UIKit
#elseif canImport(AppKit)
  import AppKit
#endif

extension VocalisColor {
  /// SwiftUI color that tracks light/dark and increased contrast.
  public var color: Color {
    Color.vocalisAdaptive { value(for: $0) }
  }
}

extension Color {
  /// A color that resolves `value` again for every appearance.
  static func vocalisAdaptive(
    _ value: @escaping @Sendable (ColorAppearance) -> SRGBColor
  ) -> Color {
    #if canImport(UIKit)
      Color(
        uiColor: UIColor { traits in
          UIColor(value(ColorAppearance(traits: traits)))
        })
    #elseif canImport(AppKit)
      Color(
        nsColor: NSColor(name: nil) { appearance in
          NSColor(value(ColorAppearance(appearance: appearance)))
        })
    #else
      Color(value(ColorAppearance(scheme: .light, contrast: .standard)))
    #endif
  }
}

extension Color {
  /// Creates a color from an ``SRGBColor``.
  public init(_ value: SRGBColor) {
    self.init(.sRGB, red: value.red, green: value.green, blue: value.blue, opacity: 1)
  }

  /// Creates the color for a semantic role.
  public init(_ role: VocalisColor) {
    self = role.color
  }
}

extension ShapeStyle where Self == Color {
  /// Semantic color as a shape style, for `foregroundStyle` and `fill`.
  public static func vocalis(_ role: VocalisColor) -> Color {
    role.color
  }
}

#if canImport(UIKit)
  extension ColorAppearance {
    init(traits: UITraitCollection) {
      self.init(
        scheme: traits.userInterfaceStyle == .dark ? .dark : .light,
        contrast: traits.accessibilityContrast == .high ? .increased : .standard
      )
    }
  }

  extension UIColor {
    convenience init(_ value: SRGBColor) {
      self.init(red: value.red, green: value.green, blue: value.blue, alpha: 1)
    }
  }
#elseif canImport(AppKit)
  extension ColorAppearance {
    init(appearance: NSAppearance) {
      let match = appearance.bestMatch(from: [
        .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
      ])
      let dark = match == .darkAqua || match == .accessibilityHighContrastDarkAqua
      let increased =
        match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua
      self.init(scheme: dark ? .dark : .light, contrast: increased ? .increased : .standard)
    }
  }

  extension NSColor {
    convenience init(_ value: SRGBColor) {
      self.init(srgbRed: value.red, green: value.green, blue: value.blue, alpha: 1)
    }
  }
#endif
