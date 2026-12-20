import SwiftUI
import Testing
import VocalisFeatures

@Suite("StatusBannerLayout")
struct StatusBannerLayoutTests {
  @Test func accessibilitySizesAlwaysStackActions() {
    #expect(StatusBannerLayout.actionsAxis(isAccessibilitySize: true) == .vertical)
  }

  @Test func standardSizesMayShareARow() {
    #expect(StatusBannerLayout.actionsAxis(isAccessibilitySize: false) == .horizontal)
  }
}
