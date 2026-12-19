import XCTest

/// L5 smoke: the placeholder screen has no accessibility audit issues.
final class AccessibilitySmokeTests: XCTestCase {
  @MainActor
  func testPlaceholderAccessibilityAudit() throws {
    let app = XCUIApplication()
    app.launchArguments = ["--vocalis-test-mode"]
    app.launch()

    let root = app.descendants(matching: .any)["vocalis.placeholder.root"]
    XCTAssertTrue(root.waitForExistence(timeout: 10))

    try app.performAccessibilityAudit()
  }
}
