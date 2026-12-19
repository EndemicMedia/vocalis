import XCTest

/// E2E-00: cold launch shows the `Vocalis` placeholder screen without a crash.
final class E2E00LaunchTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLaunchShowsVocalisPlaceholder() throws {
    let app = XCUIApplication()
    app.launch()

    let root = app.descendants(matching: .any)["vocalis.placeholder.root"]
    XCTAssertTrue(root.waitForExistence(timeout: 10), "placeholder root not found")
    XCTAssertEqual(app.state, .runningForeground)

    let title = app.staticTexts["vocalis.placeholder.title"]
    XCTAssertTrue(title.waitForExistence(timeout: 5), "placeholder title not found")
    XCTAssertEqual(title.label, "Vocalis")
  }
}
