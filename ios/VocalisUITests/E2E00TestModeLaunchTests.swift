import XCTest

/// E2E-00 variant: the app launches with each test-mode flag form.
///
/// The flag strings mirror `LaunchOptions` in `VocalisContracts`. This target
/// links no package product, so they are literals. The flag-to-mode mapping
/// itself is covered by unit and hosted tests (`LaunchOptionsTests`,
/// `AppCompositionTests`); there is no visible marker in the shell anymore.
final class E2E00TestModeLaunchTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLaunchArgumentShowsTestModeMarker() throws {
    let app = XCUIApplication()
    app.launchArguments = ["--vocalis-test-mode"]
    app.launch()

    assertPlaceholderLoaded(in: app)
  }

  @MainActor
  func testLaunchEnvironmentShowsTestModeMarker() throws {
    let app = XCUIApplication()
    app.launchEnvironment = ["UITEST_MODE": "1"]
    app.launch()

    assertPlaceholderLoaded(in: app)
  }

  @MainActor
  func testLaunchWithoutFlagsHasNoTestModeMarker() throws {
    let app = XCUIApplication()
    app.launch()

    // A live launch on a fresh simulator starts with first run.
    let skipSetUp = app.buttons["firstrun-skip"]
    if skipSetUp.waitForExistence(timeout: 3) {
      skipSetUp.tap()
    }

    assertPlaceholderLoaded(in: app)
  }

  @MainActor
  private func assertPlaceholderLoaded(in app: XCUIApplication) {
    let screen = app.descendants(matching: .any)[ShellTestDestination.home.screenIdentifier]
    XCTAssertTrue(screen.waitForExistence(timeout: 10), "home screen not found")
    XCTAssertEqual(app.state, .runningForeground)
  }
}
