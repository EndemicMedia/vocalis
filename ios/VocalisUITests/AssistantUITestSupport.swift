import XCTest

/// Launching and acting on Talk, shared by the assistant and privacy suites.
@MainActor
enum AssistantUITest {
  static let timeout: TimeInterval = 8

  static func launch(store: String, _ extra: [String: String] = [:], resetting: Bool = true)
    -> XCUIApplication
  {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V3UITestSupport.environment(store: store, resetting: resetting)
    environment.merge(extra) { _, new in new }
    app.launchEnvironment = environment
    app.launch()
    return app
  }

  static func tap(
    _ id: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
  ) {
    V4UITestSupport.scroll(to: id, in: app)
    let button = app.buttons[id].firstMatch
    XCTAssertTrue(
      button.waitForExistence(timeout: timeout), "\(id) is missing", file: file, line: line)
    button.tap()
  }

  static func elements(_ predicate: String, _ argument: String, in app: XCUIApplication)
    -> XCUIElementQuery
  {
    app.descendants(matching: .any).matching(NSPredicate(format: predicate, argument))
  }

  static func labelled(_ text: String, in app: XCUIApplication) -> XCUIElement {
    elements("label CONTAINS %@", text, in: app).firstMatch
  }

  static func identified(prefix: String, in app: XCUIApplication) -> XCUIElementQuery {
    elements("identifier BEGINSWITH %@", prefix, in: app)
  }

  /// Ends the running conversation, which has something in it.
  static func end(in app: XCUIApplication) {
    tap("talk-end", in: app)
    tap("talk-end-confirm", in: app)
    LocalDataUITest.element("talk-ended", in: app)
  }
}
