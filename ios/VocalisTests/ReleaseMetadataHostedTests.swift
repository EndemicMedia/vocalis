import XCTest

/// The App Store declarations are in the built app bundle.
final class ReleaseMetadataHostedTests: XCTestCase {
  func testPrivacyManifestDeclaresUserDefaultsAndNoTracking() throws {
    let url = try XCTUnwrap(
      Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    let manifest = try XCTUnwrap(
      PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        as? [String: Any])
    XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
    let accessed = try XCTUnwrap(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
    let reasons =
      accessed.first {
        $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
      }?["NSPrivacyAccessedAPITypeReasons"] as? [String]
    XCTAssertEqual(reasons, ["CA92.1"])
  }

  func testInfoPlistDeclaresNoNonExemptEncryption() {
    let value = Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption")
    XCTAssertEqual(value as? Bool, false)
  }
}
