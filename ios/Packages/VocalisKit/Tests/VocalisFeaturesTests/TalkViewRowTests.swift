import CoreGraphics
import Testing
import VocalisContracts

@testable import VocalisFeatures

@Suite("Talk view rows")
struct TalkViewRowTests {
  private func reason(_ view: TalkView, width: Double, height: Double) -> String? {
    TalkViewRow(
      view: view, size: CGSize(width: width, height: height),
      strings: TalkStrings(localeIdentifier: "en")
    ).unavailableReason
  }

  @Test func faceToFaceSaysWhyItIsDisabled() {
    #expect(reason(.faceToFace, width: 1100, height: 520) == "Needs a taller window")
    #expect(reason(.faceToFace, width: 375, height: 800) == "Needs a wider window")
    #expect(reason(.faceToFace, width: 600, height: 600) == nil)
  }

  @Test(arguments: [TalkView.full, .focus])
  func theOtherViewsFitEveryWindow(view: TalkView) {
    #expect(reason(view, width: 375, height: 400) == nil)
  }
}
