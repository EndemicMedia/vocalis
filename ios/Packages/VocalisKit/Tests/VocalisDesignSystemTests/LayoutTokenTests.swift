import CoreGraphics
import SwiftUI
import Testing
import VocalisContracts

@testable import VocalisDesignSystem

@Suite("Spacing, radius, and touch target tokens")
struct LayoutTokenTests {
  @Test func spacingIsAscendingOnFourPointGrid() {
    let scale = VocalisSpacing.scale
    #expect(scale == scale.sorted())
    #expect(Set(scale).count == scale.count)
    for step in scale {
      #expect(step.truncatingRemainder(dividingBy: 4) == 0)
    }
  }

  @Test func radiusIsAscending() {
    #expect(VocalisRadius.scale == VocalisRadius.scale.sorted())
    #expect(VocalisRadius.scale.allSatisfy { $0 > 0 })
  }

  @Test func touchTargetsMeetMotorAccessibilityMinimums() {
    #expect(VocalisTouchTarget.minimum >= 44)
    #expect(VocalisTouchTarget.primary >= 56)
    #expect(VocalisTouchTarget.primary >= VocalisTouchTarget.minimum)
  }

  @Test func borderWidthsAreOrdered() {
    #expect(VocalisBorderWidth.standard > 0)
    #expect(VocalisBorderWidth.strong > VocalisBorderWidth.standard)
  }
}

@Suite("Content width token")
struct ContentWidthTokenTests {
  @Test func readableWidthFitsAnIPadDetailColumnAndStaysReadable() {
    #expect(VocalisContentWidth.readable >= 480)
    #expect(VocalisContentWidth.readable <= 720)
    #expect(VocalisContentWidth.readable.truncatingRemainder(dividingBy: 4) == 0)
  }
}

@Suite("Typography tokens")
struct TypographyTokenTests {
  @Test func everyTokenUsesRelativeTextStyle() {
    let styles = Set(VocalisTypography.allCases.map { String(describing: $0.textStyle) })
    #expect(styles.count >= 6)
    for token in VocalisTypography.allCases {
      #expect(token.basePointSize >= 13, "\(token) is below the minimum text size")
    }
  }

  @Test func scaleIsMonotonicByRole() {
    #expect(VocalisTypography.largeTitle.basePointSize > VocalisTypography.title.basePointSize)
    #expect(VocalisTypography.title.basePointSize > VocalisTypography.headline.basePointSize)
    #expect(VocalisTypography.body.basePointSize > VocalisTypography.footnote.basePointSize)
    #expect(VocalisTypography.communication.basePointSize > VocalisTypography.body.basePointSize)
  }

  @Test func bodyEmphasizedSharesBodyStyleWithHeavierWeight() {
    #expect(VocalisTypography.bodyEmphasized.textStyle == VocalisTypography.body.textStyle)
    #expect(VocalisTypography.bodyEmphasized.weight == .semibold)
    #expect(VocalisTypography.body.weight == .regular)
  }

  @Test func tokenNamesAreUnique() {
    let names = VocalisTypography.allCases.map(\.rawValue)
    #expect(Set(names).count == names.count)
  }
}

@Suite("Status style tokens")
struct StatusStyleTests {
  @Test func everySeverityHasColorAndIcon() {
    for severity in StatusSeverity.allCases {
      let style = VocalisStatusStyle.style(for: severity)
      #expect(!style.symbolName.isEmpty)
    }
  }

  @Test func severitiesMapToDistinctIconsAndColors() {
    let styles = StatusSeverity.allCases.map { VocalisStatusStyle.style(for: $0) }
    #expect(Set(styles.map(\.symbolName)).count == styles.count)
    #expect(Set(styles.map(\.color)).count == styles.count)
  }

  @Test func severityMapsToExpectedColorRole() {
    #expect(VocalisStatusStyle.style(for: .info).color == .statusInfo)
    #expect(VocalisStatusStyle.style(for: .success).color == .statusSuccess)
    #expect(VocalisStatusStyle.style(for: .warning).color == .statusWarning)
    #expect(VocalisStatusStyle.style(for: .error).color == .statusError)
  }

  @Test func statusColorsMeetTextContrastOnSurfaces() {
    for severity in StatusSeverity.allCases {
      let role = VocalisStatusStyle.style(for: severity).color
      for appearance in ColorAppearance.allCases {
        for surface in [VocalisColor.background, .surface] {
          let pair = VocalisColorPair(foreground: role, background: surface, usage: .text)
          #expect(pair.passes(for: appearance))
        }
      }
    }
  }
}

@Suite("Design token guide")
struct TokenGuideTests {
  @Test func versionIsSet() {
    #expect(VocalisDesignTokens.version == 1)
  }
}
