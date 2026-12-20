/// One resolved appearance: color scheme plus contrast setting.
///
/// Every semantic color defines a value for each of the four combinations.
public struct ColorAppearance: Sendable, Equatable, Hashable, CaseIterable {
  /// Light or dark interface style.
  public enum Scheme: Sendable, CaseIterable {
    case light
    case dark
  }

  /// Standard or increased contrast (iOS "Increase Contrast").
  public enum Contrast: Sendable, CaseIterable {
    case standard
    case increased
  }

  /// Light or dark.
  public let scheme: Scheme

  /// Standard or increased contrast.
  public let contrast: Contrast

  /// Creates an appearance.
  public init(scheme: Scheme, contrast: Contrast) {
    self.scheme = scheme
    self.contrast = contrast
  }

  /// All four appearances.
  public static let allCases: [ColorAppearance] = Scheme.allCases.flatMap { scheme in
    Contrast.allCases.map { ColorAppearance(scheme: scheme, contrast: $0) }
  }
}
