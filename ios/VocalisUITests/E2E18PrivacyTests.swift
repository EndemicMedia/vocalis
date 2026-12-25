import XCTest

/// E2E-18: the controls over other people's words and saved conversations, and
/// the first-run example, which writes nothing (P3-8).
final class E2E18PrivacyTests: XCTestCase {
  private static let partnerLine = "Do you want some water?"
  private static let conversationPrefix = "history-conversation-"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testClearRemovesWhatOthersSaid() {
    let app = startListening(store: "e2e18-clear")
    XCTAssertTrue(
      AssistantUITest.labelled(Self.partnerLine, in: app)
        .waitForExistence(timeout: AssistantUITest.timeout))
    AssistantUITest.tap("talk-clear", in: app)
    XCTAssertTrue(
      AssistantUITest.labelled(Self.partnerLine, in: app)
        .waitForNonExistence(timeout: AssistantUITest.timeout))
    XCTAssertFalse(app.buttons["talk-clear"].exists, "There is nothing left to clear")
  }

  @MainActor
  func testTheSpokenNoticeIsSaidAloud() {
    let app = startListening(store: "e2e18-notice")
    AssistantUITest.tap("talk-spoken-notice", in: app)
    let line = app.descendants(matching: .any).matching(
      NSPredicate(
        format: "identifier BEGINSWITH 'talk-line-' AND label CONTAINS %@",
        "I use an app that writes down what you say"))
    XCTAssertTrue(line.firstMatch.waitForExistence(timeout: AssistantUITest.timeout))
  }

  @MainActor
  func testOneConversationCanBeDeleted() {
    let app = saveTwoConversations(store: "e2e18-delete-one")
    let rows = openHistory(in: app)
    rows.firstMatch.tap()
    AssistantUITest.tap("history-delete-conversation", in: app)
    expect(1, of: rows)
  }

  @MainActor
  func testClearingHistoryDeletesEveryConversation() {
    let app = saveTwoConversations(store: "e2e18-delete-all")
    let rows = openHistory(in: app)
    LocalDataUITest.tap("history-clear", in: app)
    LocalDataUITest.tapAction("history-clear-confirm", label: "Clear history", in: app)
    expect(0, of: rows)
  }

  @MainActor
  func testTheFirstRunExampleWritesNothing() {
    let environment = ["VOCALIS_UITEST_FIRST_RUN": "1"]
    let app = AssistantUITest.launch(store: "e2e18-example", environment)
    for id in [
      "firstrun-continue", "firstrun-continue", "firstrun-continue",
      "firstrun-answer-vocalis-speaks", "firstrun-level-standard", "firstrun-continue",
      "firstrun-see-example",
    ] {
      AssistantUITest.tap(id, in: app)
    }
    LocalDataUITest.element("firstrun-example", in: app)
    // Three steps through the four moments, then "Go to Talk".
    for _ in 0..<4 { AssistantUITest.tap("firstrun-example-next", in: app) }
    LocalDataUITest.element("talk-idle", in: app)

    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element("history-empty", in: app)
    XCTAssertEqual(AssistantUITest.identified(prefix: "history-row-", in: app).count, 0)
  }

  // MARK: Helpers

  @MainActor
  private func startListening(store: String) -> XCUIApplication {
    let app = AssistantUITest.launch(
      store: store, ["VOCALIS_UITEST_HEARD": Self.partnerLine])
    AssistantUITest.tap("talk-start", in: app)
    return app
  }

  @MainActor
  private func saveTwoConversations(store: String) -> XCUIApplication {
    let app = AssistantUITest.launch(store: store)
    for _ in 0..<2 {
      AssistantUITest.tap("talk-start", in: app)
      AssistantUITest.tap("talk-spoken-notice", in: app)
      AssistantUITest.end(in: app)
      AssistantUITest.tap("talk-ended-done", in: app)
    }
    return app
  }

  @MainActor
  private func openHistory(in app: XCUIApplication) -> XCUIElementQuery {
    LocalDataUITest.open(.history, in: app)
    let rows = AssistantUITest.identified(prefix: Self.conversationPrefix, in: app)
    expect(2, of: rows)
    return rows
  }

  @MainActor
  private func expect(_ count: Int, of rows: XCUIElementQuery, line: UInt = #line) {
    let matches = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "count == %d", count), object: rows)
    XCTAssertEqual(
      XCTWaiter.wait(for: [matches], timeout: AssistantUITest.timeout), .completed,
      "Expected \(count) conversations, found \(rows.count)", line: line)
  }
}
