import XCTest

/// E2E-13: Message mode (`20` section 6.2.10). A message is pasted, the screen
/// says what was asked and how it sounds, the user writes an answer, sees
/// other ways to say it, copies one, and closes the message.
///
/// The system Paste button cannot be pressed by a UI test, so
/// `VOCALIS_UITEST_CHAT_MESSAGE` stands in for it (and switches on a scripted
/// reader). Pressing the real button is a device check.
final class E2E13MessageTests: XCTestCase {
  private static let message =
    "Hi! Are you still OK to help on Saturday? We start at 9. Also can you bring the big table? Let me know today please"

  private enum ID {
    static let open = "talk-chat-open"
    static let empty = "talk-chat-empty"
    static let paste = "talk-chat-paste"
    static let message = "talk-chat-message"
    static let close = "talk-chat-close"
    static let copied = "talk-chat-copied"
    static let field = "talk-chat-field"
    static let otherWays = "talk-chat-other-ways"
    static let changeWords = "talk-chat-change-words"
    static let question0 = "talk-chat-question-0"
    static let question1 = "talk-chat-question-1"
    static let own = "talk-chat-wording-own"
    static let wording0 = "talk-chat-wording-wording-0"
  }

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  private func launch() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V4UITestSupport.environment(
      store: "e2e13-message", resetting: true, script: [V4UITestExpansion.happyFragmentID])
    environment["VOCALIS_UITEST_CHAT_MESSAGE"] = Self.message
    app.launchEnvironment = environment
    app.launch()
    return app
  }

  @MainActor
  private func assertLabel(
    containing text: String, in app: XCUIApplication, line: UInt = #line
  ) {
    let match = app.descendants(matching: .any)
      .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    XCTAssertTrue(match.waitForExistence(timeout: 10), "Expected '\(text)' on screen", line: line)
  }

  @MainActor
  func testPasteReadWriteCopyAndClose() {
    let app = launch()

    LocalDataUITest.tap(ID.open, in: app)
    LocalDataUITest.element(ID.empty, in: app)
    // No microphone: nothing in the screen turns it on.
    LocalDataUITest.assertText("Microphone off. Nothing is sent.", in: app)

    LocalDataUITest.tap(ID.paste, in: app)
    LocalDataUITest.element(ID.message, in: app)
    LocalDataUITest.element(ID.question0, in: app)
    LocalDataUITest.element(ID.question1, in: app)
    assertLabel(containing: "Positive", in: app)
    assertLabel(containing: "Casual", in: app)

    LocalDataUITest.type("yes saturday ok. no table, no car", into: ID.field, in: app)
    LocalDataUITest.tap(ID.otherWays, in: app)

    LocalDataUITest.element(ID.own, in: app)
    LocalDataUITest.element(ID.wording0, in: app)
    LocalDataUITest.element(ID.own + "-share", in: app)
    LocalDataUITest.element(ID.wording0 + "-share", in: app)
    LocalDataUITest.element(ID.wording0 + "-impression", in: app)
    LocalDataUITest.element(ID.changeWords, in: app)

    LocalDataUITest.tap(ID.wording0 + "-copy", in: app)
    LocalDataUITest.element(ID.copied, in: app)
    assertLabel(containing: "Copied. Now paste it in your chat app.", in: app)

    LocalDataUITest.tap(ID.close, in: app)
    LocalDataUITest.assertAbsent(ID.message, in: app)
    LocalDataUITest.assertAbsent(ID.wording0, in: app)
    LocalDataUITest.element(ID.open, in: app)
  }

  @MainActor
  func testChangeYourWordsBringsTheTextBack() {
    let app = launch()
    LocalDataUITest.tap(ID.open, in: app)
    LocalDataUITest.tap(ID.paste, in: app)
    LocalDataUITest.type("yes saturday ok", into: ID.field, in: app)
    LocalDataUITest.tap(ID.otherWays, in: app)
    LocalDataUITest.tap(ID.changeWords, in: app)
    let field = LocalDataUITest.element(ID.field, in: app)
    XCTAssertEqual(field.value as? String, "yes saturday ok")
  }
}
