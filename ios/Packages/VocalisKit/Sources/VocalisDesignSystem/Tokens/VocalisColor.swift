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
    }
  }
}
