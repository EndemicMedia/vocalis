import Testing
import VocalisContracts

@testable import VocalisDesignSystem

@Suite("Motion tokens")
struct MotionTokenTests {
  @Test func everyTokenBecomesReducedUnderReduceMotion() {
    for token in VocalisMotion.allCases {
      #expect(token.resolved(reduceMotion: true) == .reduced)
      #expect(token.resolved(reduceMotion: false) == token)
      #expect(
        token.animation(reduceMotion: true) == VocalisMotion.reduced.animation(reduceMotion: false))
    }
  }

  @Test func bounceAndDurationStayCalm() {
    for token in VocalisMotion.allCases {
      #expect(token.bounce <= 0.12)
      if token != .ambient && token != .calm {
        #expect(token.duration <= 0.5)
      }
    }
  }
}

@Suite("Surfaces")
struct SurfaceTreatmentTests {
  @Test func onlyControlsAreTranslucent() {
    let settings = VocalisAccessibilitySettings()
    for kind in SurfaceKind.allCases {
      let treatment = SurfaceTreatment.resolve(kind: kind, settings: settings)
      #expect((treatment == .translucent) == (kind == .control))
    }
  }

  @Test func contrastAndTransparencySettingsMakeControlsSolid() {
    let transparency = VocalisAccessibilitySettings(reduceTransparency: true)
    #expect(SurfaceTreatment.resolve(kind: .control, settings: transparency) == .solidOutlined)
    let contrast = VocalisAccessibilitySettings(increaseContrast: true)
    for kind in SurfaceKind.allCases {
      #expect(SurfaceTreatment.resolve(kind: kind, settings: contrast) == .solidOutlined)
    }
  }

  @Test(arguments: ColorAppearance.allCases)
  func textAndOutlinesPassOnTheCompanionTints(appearance: ColorAppearance) {
    let increased = appearance.contrast == .increased
    for tint in AtmosphereTint.allCases {
      let background = tint.value(for: appearance)
      for role in [VocalisColor.textPrimary, .textSecondary, .primary, .statusError] {
        let ratio = SRGBColor.contrastRatio(role.value(for: appearance), background)
        #expect(ratio >= (increased ? 7 : 4.5), "\(role) on \(tint) \(appearance)")
      }
      let outline = SRGBColor.contrastRatio(
        VocalisColor.border.value(for: appearance), background)
      #expect(outline >= (increased ? 4.5 : 3), "border on \(tint) \(appearance)")
    }
  }
}

@Suite("Canvas tokens and strings")
struct CanvasTokenTests {
  @Test func touchTargetsAndRadiiMatchTheSpecification() {
    #expect(VocalisTouchTarget.talk == 72)
    #expect(VocalisTouchTarget.place == 76)
    #expect(VocalisRadius.card == 24)
    #expect(VocalisRadius.panel == 32)
  }

  @Test func switcherHasTheFourPlacesInOrder() {
    let items = PlaceItem.standard(strings: CanvasStrings(localeIdentifier: "en"))
    #expect(items.map(\.title) == ["Talk", "Phrases", "History", "Settings"])
    let portuguese = PlaceItem.standard(strings: CanvasStrings(localeIdentifier: "pt-BR"))
    #expect(portuguese.map(\.title) == ["Conversa", "Frases", "Histórico", "Ajustes"])
  }

  @Test(arguments: ["en", "pt-BR"])
  func everyCanvasKeyResolves(locale: String) {
    let shell = ShellStrings(localeIdentifier: locale)
    for key in CanvasStringKey.all {
      #expect(shell.hasTranslation(for: key), "\(locale) lacks \(key)")
    }
  }

  @Test func statusSummaryIsOneSentencePerPart() {
    let strings = CanvasStrings(localeIdentifier: "en")
    let summary = strings.statusSummary(
      hearing: .listening,
      readings: [
        Reading(kind: .tone, value: .negative, isProbable: true),
        Reading(kind: .style, value: .formal),
      ])
    #expect(
      summary == "How it is going. Listening. Tone, probably: Negative. Style: Formal.")
  }
}
