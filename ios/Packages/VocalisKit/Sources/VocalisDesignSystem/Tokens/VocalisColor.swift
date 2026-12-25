/// Semantic color roles.
///
/// Choose by role, not by hue. Each role has light, dark, and
/// increased-contrast values. Contrast of every supported pair is verified by
/// `VocalisColorPair.audited` and its unit tests (NFR-030, NFR-036).
public enum VocalisColor: String, Sendable, CaseIterable {
  /// Screen background.
  case background

  /// Cards, sheets, and grouped content on top of `background`.
  case surface

  /// Main text and icons on `background` and `surface`.
  case textPrimary

  /// Supporting text and icons on `background` and `surface`.
  case textSecondary

  /// Primary action fill and brand accent.
  case primary

  /// Text and icons on `primary`.
  case onPrimary

  /// Secondary action fill.
  case secondary

  /// Text and icons on `secondary`.
  case onSecondary

  /// Control outlines and separators that must stay visible (3:1).
  case border

  /// Keyboard and Switch Control focus indicator.
  case focusRing

  /// Informational text and icons. Always paired with an icon and text.
  case statusInfo

  /// Success text and icons. Always paired with an icon and text.
  case statusSuccess

  /// Warning text and icons. Always paired with an icon and text.
  case statusWarning

  /// Error text and icons. Always paired with an icon and text.
  case statusError

  /// Soft accent fill: the user's own lines, tips, selected chips.
  case accentSoft

  /// Hairlines. Decoration only.
  case separator

  /// Text on a solid Stop.
  case onUrgent

  /// The status frame, the question box and the Why panel.
  case statusFill

  /// The line around the status. Decoration, never the only sign.
  case statusFrame

  /// The ground of "Your answer".
  case zoneYou

  /// The line around "Your answer".
  case zoneYouLine

  /// The other person: their label, leading line and question.
  case them

  /// The fill of the other person's question box.
  case themSoft

  /// Atmosphere, default and Neutral. Increase Contrast has none.
  case atmosphereNeutral

  /// Atmosphere, tone Negative. Increase Contrast has none.
  case atmosphereWarm

  /// Atmosphere, tone Positive. Increase Contrast has none.
  case atmosphereCool

  /// The sRGB value of this role in the given appearance.
  public func value(for appearance: ColorAppearance) -> SRGBColor {
    SRGBColor(hex: palette(for: appearance))
  }

  private func palette(for appearance: ColorAppearance) -> UInt32 {
    let increased = appearance.contrast == .increased
    switch appearance.scheme {
    case .light:
      return increased ? lightIncreased : lightStandard
    case .dark:
      return increased ? darkIncreased : darkStandard
    }
  }

  private var lightStandard: UInt32 {
    switch self {
    case .background: 0xF5F6F8
    case .surface: 0xFFFFFF
    case .textPrimary: 0x1B1F24
    case .textSecondary: 0x4A5260
    case .primary: 0x1F5FBF
    case .onPrimary: 0xFFFFFF
    case .secondary: 0xE3E8F0
    case .onSecondary: 0x1B1F24
    case .border: 0x7A8494
    case .focusRing: 0x1F5FBF
    case .statusInfo: 0x1F5FBF
    case .statusSuccess: 0x1B7A3D
    case .statusWarning: 0x8A5A00
    case .statusError: 0xB3261E
    case .accentSoft: 0xE4EDFB
    case .separator: 0xD9DEE6
    case .onUrgent: 0xFFFFFF
    case .statusFill: 0xE4E8EF
    case .statusFrame: 0xAEB8C7
    case .zoneYou: 0xE4EDFB
    case .zoneYouLine: 0xA9C3EC
    case .them: 0x0B6660
    case .themSoft: 0xDCF1EE
    case .atmosphereNeutral: 0xDDE8FC
    case .atmosphereWarm: 0xF6E4C8
    case .atmosphereCool: 0xCFEFE7
    }
  }

  private var lightIncreased: UInt32 {
    switch self {
    case .background: 0xFFFFFF
    case .surface: 0xFFFFFF
    case .textPrimary: 0x000000
    case .textSecondary: 0x2E3440
    case .primary: 0x0B3F94
    case .onPrimary: 0xFFFFFF
    case .secondary: 0xD5DCE8
    case .onSecondary: 0x000000
    case .border: 0x4A5260
    case .focusRing: 0x0B3F94
    case .statusInfo: 0x0B3F94
    case .statusSuccess: 0x0F5C2A
    case .statusWarning: 0x6B4300
    case .statusError: 0x8E1510
    case .accentSoft: 0xD6E4FA
    case .separator: 0x4A5260
    case .onUrgent: 0xFFFFFF
    case .statusFill: 0xFFFFFF
    case .statusFrame: 0x4A5260
    case .zoneYou: 0xFFFFFF
    case .zoneYouLine: 0x0B3F94
    case .them: 0x044A45
    case .themSoft: 0xFFFFFF
    case .atmosphereNeutral: 0xFFFFFF
    case .atmosphereWarm: 0xFFFFFF
    case .atmosphereCool: 0xFFFFFF
    }
  }

  private var darkStandard: UInt32 {
    switch self {
    case .background: 0x101317
    case .surface: 0x1C2128
    case .textPrimary: 0xF2F4F7
    case .textSecondary: 0xB4BCC8
    case .primary: 0x6FA3F5
    case .onPrimary: 0x0B1220
    case .secondary: 0x2B3340
    case .onSecondary: 0xF2F4F7
    case .border: 0x7C8696
    case .focusRing: 0x6FA3F5
    case .statusInfo: 0x6FA3F5
    case .statusSuccess: 0x5ED18A
    case .statusWarning: 0xF0B84A
    case .statusError: 0xFF8A80
    case .accentSoft: 0x1A2A44
    case .separator: 0x2E3641
    case .onUrgent: 0x1B0A08
    case .statusFill: 0x0B0E12
    case .statusFrame: 0x4A5565
    case .zoneYou: 0x16243B
    case .zoneYouLine: 0x36558A
    case .them: 0x6FE0D2
    case .themSoft: 0x0F2F37
    case .atmosphereNeutral: 0x172848
    case .atmosphereWarm: 0x38290F
    case .atmosphereCool: 0x0F2E2B
    }
  }

  private var darkIncreased: UInt32 {
    switch self {
    case .background: 0x000000
    case .surface: 0x0E1115
    case .textPrimary: 0xFFFFFF
    case .textSecondary: 0xD8DEE8
    case .primary: 0x9CC2FF
    case .onPrimary: 0x000000
    case .secondary: 0x2B3340
    case .onSecondary: 0xFFFFFF
    case .border: 0xB4BCC8
    case .focusRing: 0x9CC2FF
    case .statusInfo: 0x9CC2FF
    case .statusSuccess: 0x86E8AB
    case .statusWarning: 0xFFD27A
    case .statusError: 0xFFB3AD
    case .accentSoft: 0x14233B
    case .separator: 0xB4BCC8
    case .onUrgent: 0x000000
    case .statusFill: 0x000000
    case .statusFrame: 0xB4BCC8
    case .zoneYou: 0x000000
    case .zoneYouLine: 0x9CC2FF
    case .them: 0x9FF0E6
    case .themSoft: 0x000000
    case .atmosphereNeutral: 0x000000
    case .atmosphereWarm: 0x000000
    case .atmosphereCool: 0x000000
    }
  }
}
