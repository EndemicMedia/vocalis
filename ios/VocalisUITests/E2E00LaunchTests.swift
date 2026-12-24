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

    // A live launch on a fresh simulator starts with first run.
    let skipSetUp = app.buttons["firstrun-skip"]
    if skipSetUp.waitForExistence(timeout: 3) {
      skipSetUp.tap()
    }

    let screen = app.descendants(matching: .any)[ShellTestDestination.home.screenIdentifier]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(screen, timeout: ShellUITestSupport.launchTimeout),
      "home screen not found"
    )
    XCTAssertEqual(app.state, .runningForeground)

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

    // The budget applies to the median of three cold launches. One sample on a
    // shared CI runner mostly measures the runner: `launch()` includes XCTest
    // session setup, and in run ff9c88f it was 5.1 s of a 5.3 s total while the
    // shell was found 0.24 s after it returned.
    let homeScreenQuery = app.descendants(matching: .any).matching(
      identifier: ShellTestDestination.home.screenIdentifier
    )
    var totals: [TimeInterval] = []
    var notes: [String] = []
    for sample in 1...3 {
      if sample > 1 {
        app.terminate()
      }
      let startTime = CFAbsoluteTimeGetCurrent()
      app.launch()
      let launchFinishedTime = CFAbsoluteTimeGetCurrent()
      XCTAssertTrue(
        ShellUITestSupport.ensureExists(
          homeScreenQuery.element(boundBy: 0),
          timeout: ShellUITestSupport.launchTimeout
        ),
        "E2E-00: home screen '\(ShellTestDestination.home.screenIdentifier)' not found on cold launch"
      )
      let shellReadyTime = CFAbsoluteTimeGetCurrent()
      totals.append(shellReadyTime - startTime)
      notes.append(
        String(
          format: "sample %d total=%.3fs launchCall=%.3fs readyAfterLaunch=%.3fs",
          sample,
          shellReadyTime - startTime,
          launchFinishedTime - startTime,
          shellReadyTime - launchFinishedTime
        ))
    }
    let medianSeconds = totals.sorted()[1]

    let timingNote =
      String(
        format: "E2E-00 cold launch (simulator): median=%.3fs budget=%.1fs; ",
        medianSeconds,
        coldLaunchBudgetSeconds
      ) + notes.joined(separator: "; ")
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
      medianSeconds,
      coldLaunchBudgetSeconds,
      "E2E-00: cold launch exceeded NFR-007 budget (\(timingNote))"
    )

    let screen = app.descendants(matching: .any)[ShellTestDestination.home.screenIdentifier]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(screen, timeout: ShellUITestSupport.defaultTimeout)
    )
    ShellUITestSupport.assertActiveScreen(.home, in: app)
  }
}
