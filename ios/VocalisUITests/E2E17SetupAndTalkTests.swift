import XCTest

/// E2E-17: what set-up chose is kept, and the Talk controls that depend on no
/// reading are there.
final class E2E17SetupAndTalkTests: XCTestCase {
  private static let timeout: TimeInterval = 8
  private static let store = "e2e17-setup"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testTheLevelIsChosenOnceAndSurvivesARelaunch() {
    let environment = ["VOCALIS_UITEST_FIRST_RUN": "1"]
    let app = launch(resetting: true, environment)
    for id in [
      "firstrun-continue", "firstrun-continue", "firstrun-continue",
      "firstrun-answer-vocalis-speaks", "firstrun-level-simple", "firstrun-continue",
      "firstrun-continue",
    ] {
      V4UITestSupport.scroll(to: id, in: app)
      tap(id, in: app)
    }
    XCTAssertTrue(app.buttons["talk-start"].waitForExistence(timeout: Self.timeout))

    app.terminate()
    let relaunched = launch(resetting: false, environment)
    XCTAssertTrue(relaunched.buttons["talk-start"].waitForExistence(timeout: Self.timeout))
    XCTAssertFalse(relaunched.buttons["firstrun-continue"].exists, "Set-up ran again")
    ShellUITestSupport.tapTab(.settings, in: relaunched)
    tap("settings-section-showing", in: relaunched)
    V4UITestSupport.scroll(to: "settings-level-simple", in: relaunched)
    XCTAssertTrue(relaunched.buttons["settings-level-simple"].isSelected)
  }

  @MainActor
  func testAWordingShowsHowItMayLand() {
    let app = launch(
      resetting: true,
      [
        "VOCALIS_UITEST_CHAT_MESSAGE": "Are you coming?",
        "VOCALIS_UITEST_EXPANSION_SCRIPT": "en-everyday-water",
      ])
    tap("talk-type", in: app)
    V4UITestSupport.typeFragment("water later", in: app)
    tap(ExpansionUIIdentifier.submit, in: app)
    LocalDataUITest.element("talk-choosing", in: app, timeout: Self.timeout)
    let note = app.descendants(matching: .any).matching(
      NSPredicate(format: "label CONTAINS[c] %@", "polite"))
    XCTAssertTrue(note.firstMatch.waitForExistence(timeout: Self.timeout))
  }

  /// No reader result: the status has no "Why?", so the tip brings its own.
  @MainActor
  func testATipWithoutAReadingCanBeMarkedNotHelpful() {
    let app = launch(
      resetting: true, ["VOCALIS_UITEST_HEARD": "Are you there?|Do you want some water?"])
    tap("talk-start", in: app)
    V4UITestSupport.scroll(to: "talk-help-why", in: app)
    tap("talk-help-why", in: app)
    V4UITestSupport.scroll(to: "talk-help-not-helpful", in: app)
    tap("talk-help-not-helpful", in: app)
    XCTAssertTrue(app.buttons["talk-help-why"].waitForNonExistence(timeout: Self.timeout))
  }

  @MainActor
  func testFocusKeepsTheNoticeAndClearInReach() {
    let app = launch(resetting: true, ["VOCALIS_UITEST_HEARD": "Do you want some water?"])
    tap("talk-start", in: app)
    V4UITestSupport.scroll(to: "talk-view", in: app)
    tap("talk-view", in: app)
    V4UITestSupport.scroll(to: "talk-view-focus", in: app)
    tap("talk-view-focus", in: app)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    tap("panel-close", in: app)
    XCTAssertTrue(app.buttons["talk-spoken-notice"].waitForExistence(timeout: Self.timeout))
    XCTAssertTrue(app.buttons["talk-clear"].waitForExistence(timeout: Self.timeout))
  }

  @MainActor
  func testAStoreThatDoesNotOpenKeepsStopAndUrgent() {
    let app = launch(resetting: true, ["VOCALIS_UITEST_STORE_FAILURE": "1"])
    XCTAssertTrue(app.buttons["store-failure-stop"].waitForExistence(timeout: Self.timeout))
    V4UITestSupport.scroll(to: "store-failure-urgent", in: app)
    tap("store-failure-urgent", in: app)
    let tile = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier BEGINSWITH %@", "urgent-"))
    XCTAssertTrue(tile.firstMatch.waitForExistence(timeout: Self.timeout))
  }

  @MainActor
  private func launch(resetting: Bool, _ extra: [String: String]) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V3UITestSupport.environment(store: Self.store, resetting: resetting)
    environment.merge(extra) { _, new in new }
    app.launchEnvironment = environment
    app.launch()
    return app
  }

  @MainActor
  private func tap(_ id: String, in app: XCUIApplication) {
    let button = app.buttons[id]
    XCTAssertTrue(button.waitForExistence(timeout: Self.timeout), "\(id) is missing")
    button.tap()
  }
}
