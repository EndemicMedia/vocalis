/// Colour of the atmosphere behind the canvas.
public enum AtmosphereTone: Sendable, CaseIterable {
  /// Default and tone Neutral.
  case neutral
  /// Tone Negative.
  case warm
  /// Tone Positive.
  case cool
  /// Tone Mixed: one warm and one cool blob.
  case mixed
  /// Tone Unclear.
  case grey
  /// Flat background.
  case off
}

/// Atmosphere constants that are not colour roles (section 3.2). Contrast is
/// tested with the roles.
public enum AtmosphereTint: Sendable, CaseIterable {
  case lilac
  case paleTeal
  case grey

  /// Value in the given appearance. Increase Contrast has no atmosphere, so it
  /// gets the flat background.
  public func value(for appearance: ColorAppearance) -> SRGBColor {
    if appearance.contrast == .increased {
      return VocalisColor.background.value(for: appearance)
    }
    let dark = appearance.scheme == .dark
    switch self {
    case .lilac: return SRGBColor(hex: dark ? 0x261D44 : 0xEAE4FB)
    case .paleTeal: return SRGBColor(hex: dark ? 0x10302F : 0xDDF0F4)
    case .grey: return SRGBColor(hex: dark ? 0x1A1F27 : 0xE3E7ED)
    }
  }
}
