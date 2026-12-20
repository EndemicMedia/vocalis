import XCTest

/// E2E-00: cold launch reaches the Vocalis shell cleanly within the simulator budget.
final class E2E00LaunchTests: XCTestCase {
  /// NFR-007 cold launch target (excluding first model compile): < 5.0 s.
  private let coldLaunchBudgetSeconds: TimeInterval = 5.0

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLaunchShowsVocalisPlaceholder() throws {
    let app = XCUIApplication()
    app.launch()

    let root = app.descendants(matching: .any)[ShellUITestIdentifiers.placeholderRoot]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(root, timeout: ShellUITestSupport.launchTimeout),
      "placeholder root not found"
    )
    XCTAssertEqual(app.state, .runningForeground)

    let title = app.staticTexts[ShellUITestIdentifiers.placeholderTitle]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(title, timeout: ShellUITestSupport.defaultTimeout),
      "placeholder title not found"
    )
    XCTAssertEqual(title.label, "Vocalis")

    ShellUITestSupport.assertActiveScreen(.home, in: app)
  }

  @MainActor
  func testColdLaunchToShellInTestModeWithinBudget() throws {
    let app = XCUIApplication()
    app.launchArguments = [ShellUITestIdentifiers.testModeArgument]

    // On a freshly erased simulator, the very first launch pays one-time
    // CoreSimulator/testmanagerd app-registration overhead unrelated to app startup.
    // Prime once if the app has never run, then terminate so the timed launch is a
    // true cold process launch without termination or first-registration noise.
    if app.state == .notRunning {
      app.launch()
    }
    app.terminate()

    let startTime = CFAbsoluteTimeGetCurrent()
    app.launch()
    let launchFinishedTime = CFAbsoluteTimeGetCurrent()

    let homeScreenQuery = app.descendants(matching: .any).matching(
      identifier: ShellTestDestination.home.screenIdentifier
    )
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(
        homeScreenQuery.element(boundBy: 0),
        timeout: ShellUITestSupport.launchTimeout
      ),
      "E2E-00: home screen '\(ShellTestDestination.home.screenIdentifier)' not found on cold launch"
    )
    let shellReadyTime = CFAbsoluteTimeGetCurrent()

    let totalSeconds = shellReadyTime - startTime
    let launchCallSeconds = launchFinishedTime - startTime
    let postLaunchReadySeconds = shellReadyTime - launchFinishedTime

    let timingNote = String(
      format:
        "E2E-00 cold launch (simulator): total=%.3fs launchCall=%.3fs readyAfterLaunch=%.3fs budget=%.1fs",
      totalSeconds,
      launchCallSeconds,
      postLaunchReadySeconds,
      coldLaunchBudgetSeconds
    )
    let attachment = XCTAttachment(string: timingNote)
    attachment.name = "e2e-00-cold-launch-timing"
    attachment.lifetime = .keepAlways
    add(attachment)

    XCTAssertEqual(app.state, .runningForeground)
    XCTAssertEqual(
      homeScreenQuery.count,
      1,
      "E2E-00: expected unique home screen '\(ShellTestDestination.home.screenIdentifier)'"
    )
    XCTAssertLessThan(
      totalSeconds,
      coldLaunchBudgetSeconds,
      "E2E-00: cold launch exceeded NFR-007 budget (\(timingNote))"
    )

    let root = app.descendants(matching: .any)[ShellUITestIdentifiers.placeholderRoot]
    XCTAssertTrue(ShellUITestSupport.ensureExists(root, timeout: ShellUITestSupport.defaultTimeout))
    let title = app.staticTexts[ShellUITestIdentifiers.placeholderTitle]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(title, timeout: ShellUITestSupport.defaultTimeout)
    )
    XCTAssertEqual(title.label, "Vocalis")
    let testMode = app.staticTexts[ShellUITestIdentifiers.placeholderTestMode]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(testMode, timeout: ShellUITestSupport.defaultTimeout),
      "E2E-00: test mode marker missing with canonical launch flag"
    )

    ShellUITestSupport.assertActiveScreen(.home, in: app)
  }
}
