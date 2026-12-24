import Testing
import VocalisContracts

@Suite struct CanvasMetricsTests {
  private func layout(
    _ width: Double, _ height: Double, compact: Bool = false, accessibility: Bool = false,
    line: Double = 22
  ) -> CanvasMetrics {
    CanvasMetrics(
      width: width, height: height, isCompactWidth: compact,
      isAccessibilitySize: accessibility, bodyLineHeight: line)
  }

  @Test func standardTextSizesOfSectionFive() {
    #expect(layout(1210, 834).layout == .wide)
    #expect(layout(1366, 1024).layout == .wide)
    #expect(layout(1100, 520).layout == .wide)
    #expect(layout(834, 1210).layout == .medium)
    #expect(layout(900, 700).layout == .medium)
    #expect(layout(500, 700, compact: true).layout == .compact)
    #expect(layout(375, 600, compact: true).layout == .compact)
    #expect(layout(320, 834, compact: true).layout == .compact)
    // A narrow window is compact even when the size class says regular.
    #expect(layout(599, 800).layout == .compact)
    #expect(layout(600, 800).layout == .medium)
    #expect(layout(1000, 800).layout == .wide)
  }

  @Test func shortIsMeasuredInLinesOfText() {
    #expect(layout(1100, 520).isShort)
    #expect(!layout(1210, 834).isShort)
    #expect(layout(1210, 834, accessibility: true, line: 62).isShort)
  }

  @Test func accessibilitySizesUseTheSideColumnOnlyInShortLandscape() {
    #expect(layout(1210, 834, accessibility: true, line: 62).layout == .largeShort)
    #expect(layout(834, 1210, accessibility: true, line: 62).layout == .largeTall)
    #expect(layout(834, 1210, accessibility: true, line: 33).layout == .largeTall)
    #expect(layout(1210, 834, accessibility: true, line: 28).layout == .largeTall)
    #expect(layout(500, 450, compact: true, accessibility: true, line: 62).layout == .largeTall)
  }

  @Test func bottomSwitcherTakesAtMostItsShareOfTheWindow() {
    let fraction = CanvasMetrics.bottomSwitcherHeightFraction
    #expect(fraction == 0.4)
    let maximum = CanvasMetrics.bottomSwitcherMaximumHeight(height:)
    #expect(abs(maximum(600) - 240) < 0.001)
    #expect(maximum(0) == 0)
    #expect(maximum(-10) == 0)
    #expect(maximum(300) < maximum(600))
  }

  @Test func shortcutsAreUniqueAndCoverEveryPlace() {
    let keys = CanvasShortcut.allCases.map(\.key)
    #expect(Set(keys).count == keys.count)
    #expect(CanvasShortcut.allCases.compactMap(\.destination) == AppDestination.allCases)
  }
}
