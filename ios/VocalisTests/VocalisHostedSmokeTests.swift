import XCTest

@testable import Vocalis

/// Hosted smoke tests: they run inside the `Vocalis` app process on the iPad
/// simulator, so `Bundle.main` is the app bundle.
final class VocalisHostedSmokeTests: XCTestCase {
  func testRunsInsideVocalisAppHost() {
    XCTAssertEqual(Bundle.main.bundleIdentifier, "com.vocalis.app")
  }

  func testAppIsIPadOnly() {
    let deviceFamily = Bundle.main.object(forInfoDictionaryKey: "UIDeviceFamily") as? [Int]
    XCTAssertEqual(deviceFamily, [2])
  }

  func testMinimumOSVersionIsIPadOS18() {
    let minimumOS = Bundle.main.object(forInfoDictionaryKey: "MinimumOSVersion") as? String
    XCTAssertEqual(minimumOS, "18.0")
  }
}
