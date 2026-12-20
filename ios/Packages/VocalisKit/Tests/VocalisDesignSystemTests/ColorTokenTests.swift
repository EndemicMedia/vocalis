import Testing

@testable import VocalisDesignSystem

@Suite("Color tokens")
struct ColorTokenTests {
  @Test func everyRoleResolvesInAllFourAppearances() {
    #expect(ColorAppearance.allCases.count == 4)
    for role in VocalisColor.allCases {
      for appearance in ColorAppearance.allCases {
        let value = role.value(for: appearance)
        for component in [value.red, value.green, value.blue] {
          #expect((0...1).contains(component))
        }
      }
    }
  }

  @Test func requiredSemanticRolesExist() {
    let names = Set(VocalisColor.allCases.map(\.rawValue))
    let required: Set<String> = [
      "primary", "secondary", "statusSuccess", "statusWarning", "statusError", "statusInfo",
      "surface", "background", "textPrimary", "textSecondary",
    ]
    #expect(required.isSubset(of: names))
  }

  @Test func hexInitializerDecodesComponents() {
    let color = SRGBColor(hex: 0xFF8000)
    #expect(color.red == 1)
    #expect(abs(color.green - 128.0 / 255.0) < 0.000_001)
    #expect(color.blue == 0)
  }

  @Test func contrastRatioMatchesWCAGReferenceValues() {
    let black = SRGBColor(hex: 0x000000)
    let white = SRGBColor(hex: 0xFFFFFF)
    #expect(abs(SRGBColor.contrastRatio(black, white) - 21) < 0.001)
    #expect(abs(SRGBColor.contrastRatio(white, white) - 1) < 0.001)
    #expect(SRGBColor.contrastRatio(black, white) == SRGBColor.contrastRatio(white, black))
  }

  @Test func increasedContrastNeverLowersTextContrast() {
    for pair in VocalisColorPair.audited {
      for scheme in ColorAppearance.Scheme.allCases {
        let standard = ColorAppearance(scheme: scheme, contrast: .standard)
        let increased = ColorAppearance(scheme: scheme, contrast: .increased)
        #expect(pair.ratio(for: increased) >= pair.ratio(for: standard) - 0.000_001)
      }
    }
  }

  @Test func lightAndDarkDiffer() {
    let light = ColorAppearance(scheme: .light, contrast: .standard)
    let dark = ColorAppearance(scheme: .dark, contrast: .standard)
    #expect(VocalisColor.background.value(for: light) != VocalisColor.background.value(for: dark))
    #expect(
      VocalisColor.textPrimary.value(for: light) != VocalisColor.textPrimary.value(for: dark))
  }
}

@Suite("Color contrast audit")
struct ColorContrastAuditTests {
  @Test func auditedPairsCoverEveryTextRoleOnBothSurfaces() {
    let textRoles: [VocalisColor] = [
      .textPrimary, .textSecondary, .statusInfo, .statusSuccess, .statusWarning, .statusError,
    ]
    for role in textRoles {
      for surface in [VocalisColor.background, .surface] {
        #expect(
          VocalisColorPair.audited.contains {
            $0.foreground == role && $0.background == surface && $0.usage == .text
          }, "missing \(role) on \(surface)")
      }
    }
    #expect(
      VocalisColorPair.audited.contains { $0.foreground == .onPrimary && $0.background == .primary }
    )
    #expect(
      VocalisColorPair.audited.contains {
        $0.foreground == .onSecondary && $0.background == .secondary
      })
  }

  @Test(arguments: ColorAppearance.allCases)
  func everyAuditedPairMeetsMinimumContrast(appearance: ColorAppearance) {
    for pair in VocalisColorPair.audited {
      let ratio = pair.ratio(for: appearance)
      let minimum = pair.minimumRatio(for: appearance)
      #expect(
        ratio >= minimum,
        "\(pair.foreground) on \(pair.background) \(appearance): \(ratio) < \(minimum)")
    }
  }

  @Test func minimumRatiosFollowWCAG() {
    let text = VocalisColorPair(foreground: .textPrimary, background: .background, usage: .text)
    let nonText = VocalisColorPair(foreground: .border, background: .background, usage: .nonText)
    let standard = ColorAppearance(scheme: .light, contrast: .standard)
    let increased = ColorAppearance(scheme: .light, contrast: .increased)
    #expect(text.minimumRatio(for: standard) == 4.5)
    #expect(text.minimumRatio(for: increased) == 7)
    #expect(nonText.minimumRatio(for: standard) == 3)
    #expect(nonText.minimumRatio(for: increased) == 4.5)
  }

  @Test func passesDetectsFailingPair() {
    let weak = VocalisColorPair(foreground: .surface, background: .background, usage: .text)
    let appearance = ColorAppearance(scheme: .light, contrast: .standard)
    #expect(!weak.passes(for: appearance))
  }
}
