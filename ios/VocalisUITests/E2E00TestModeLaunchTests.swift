import XCTest

/// E2E-00 variant: launch flags select test mode, and the view tree receives it.
///
/// The flag strings mirror `LaunchOptions` in `VocalisContracts`. This target
/// links no package product, so they are literals.
final class E2E00TestModeLaunchTests: XCTestCase {
  private let testModeMarker = "vocalis.placeholder.testMode"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLaunchArgumentShowsTestModeMarker() throws {
    let app = XCUIApplication()
    app.launchArguments = ["--vocalis-test-mode"]
    app.launch()

    assertPlaceholderLoaded(in: app)
    XCTAssertTrue(
      app.staticTexts[testModeMarker].waitForExistence(timeout: 5),
      "test mode marker not found"
    )
  }

  @MainActor
  func testLaunchEnvironmentShowsTestModeMarker() throws {
    let app = XCUIApplication()
    app.launchEnvironment = ["UITEST_MODE": "1"]
    app.launch()

    assertPlaceholderLoaded(in: app)
    XCTAssertTrue(
      app.staticTexts[testModeMarker].waitForExistence(timeout: 5),
      "test mode marker not found"
    )
  }

  @MainActor
  func testLaunchWithoutFlagsHasNoTestModeMarker() throws {
    let app = XCUIApplication()
    app.launch()

    assertPlaceholderLoaded(in: app)
    XCTAssertFalse(app.staticTexts[testModeMarker].exists)
  }

  @MainActor
  private func assertPlaceholderLoaded(in app: XCUIApplication) {
    let title = app.staticTexts["vocalis.placeholder.title"]
    XCTAssertTrue(title.waitForExistence(timeout: 10), "placeholder title not found")
    XCTAssertEqual(app.state, .runningForeground)
  }
}
