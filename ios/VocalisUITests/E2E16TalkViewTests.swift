import XCTest

/// E2E-16: choosing a view keeps the conversation, and the app opens in it.
final class E2E16TalkViewTests: XCTestCase {
  private static let question = "Do you want some water?"
  private static let draft = "water later"
  private static let store = "e2e16-view"
  private static let timeout: TimeInterval = 8

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testPickingFocusKeepsTheConversationAndSurvivesARelaunch() {
    let app = launch(resetting: true)
    tap("talk-start", in: app)
    LocalDataUITest.element("talk-your-turn", in: app, timeout: Self.timeout)
    tap("talk-type", in: app)
    V4UITestSupport.typeFragment(Self.draft, in: app)

    openViewPanel(in: app)
    tap("talk-view-focus", in: app)
    XCTAssertTrue(app.buttons["talk-view-focus"].isSelected)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    tap("panel-close", in: app)

    let field = app.descendants(matching: .any).matching(identifier: ExpansionUIIdentifier.input)
    XCTAssertEqual(field.firstMatch.value as? String, Self.draft, "The draft is gone")
    let asked = app.descendants(matching: .any).matching(
      NSPredicate(format: "label CONTAINS %@", Self.question))
    XCTAssertTrue(asked.firstMatch.exists, "The question is gone")
    XCTAssertTrue(app.descendants(matching: .any)["talk-your-turn"].exists)

    app.terminate()
    let relaunched = launch(resetting: false)
    tap("talk-start", in: relaunched)
    openViewPanel(in: relaunched)
    XCTAssertTrue(relaunched.buttons["talk-view-focus"].isSelected, "Focus was not kept")
  }

  @MainActor
  private func launch(resetting: Bool) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V3UITestSupport.environment(store: Self.store, resetting: resetting)
    environment["VOCALIS_UITEST_PARTNER_SAYS"] = Self.question
    app.launchEnvironment = environment
    app.launch()
    return app
  }

  @MainActor
  private func openViewPanel(in app: XCUIApplication) {
    V4UITestSupport.scroll(to: "talk-view", in: app)
    tap("talk-view", in: app)
    V4UITestSupport.scroll(to: "talk-view-focus", in: app)
  }

  @MainActor
  private func tap(_ id: String, in app: XCUIApplication) {
    let button = app.buttons[id]
    XCTAssertTrue(button.waitForExistence(timeout: Self.timeout), "\(id) is missing")
    button.tap()
  }
}
