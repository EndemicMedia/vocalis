#if canImport(UIKit)
  import SwiftUI
  import Testing
  import UIKit

  @testable import VocalisDesignSystem

  @MainActor
  @Suite("Touch target layout")
  struct TouchTargetLayoutTests {
    @Test(arguments: [false, true])
    func tinyContentExpandsToTokenSize(primary: Bool) {
      let side = primary ? VocalisTouchTarget.primary : VocalisTouchTarget.minimum
      let label = Color.clear
        .frame(width: 8, height: 8)
        .vocalisTouchTarget(primary: primary)
      let size = UIHostingController(rootView: Button(action: {}) { label })
        .sizeThatFits(in: CGSize(width: 400, height: 400))
      #expect(size.width >= side)
      #expect(size.height >= side)
    }

    @Test func largeContentIsNotClipped() {
      let label = Color.clear
        .frame(width: 200, height: 120)
        .vocalisTouchTarget()
      let size = UIHostingController(rootView: label)
        .sizeThatFits(in: CGSize(width: 400, height: 400))
      #expect(size.width >= 200)
      #expect(size.height >= 120)
    }
  }
#endif
