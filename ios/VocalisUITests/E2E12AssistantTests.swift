import XCTest

/// E2E-12, E2E-14 and E2E-15: a scripted conversation from the first caption to
/// a copied reply, what End leaves behind, and the listening indicator.
final class E2E12AssistantTests: XCTestCase {
  private static let question = "Do you want some water?"
  private static let partnerLines = [
    "The bus was late today.", "My sister is visiting.", "We painted the kitchen.", question,
  ]
  private static let conversationPrefix = "history-conversation-"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  // MARK: E2E-12

  @MainActor
  func testCaptionsQuestionReadingsReplyAndCopy() {
    let app = AssistantUITest.launch(
      store: "e2e12",
      [
        "VOCALIS_UITEST_HEARD": Self.question,
        "VOCALIS_UITEST_READING": "asked",
        "VOCALIS_UITEST_EXPANSION_SCRIPT": "en-everyday-water",
      ])
    AssistantUITest.tap("talk-start", in: app)

    let asked = LocalDataUITest.element("talk-asked", in: app)
    XCTAssertTrue(
      asked.descendants(matching: .any).matching(
        NSPredicate(format: "label CONTAINS %@", Self.question)
      ).firstMatch.waitForExistence(timeout: AssistantUITest.timeout))
    assertStatus(contains: "Neutral", in: app)
    assertStatus(contains: "Casual", in: app)

    AssistantUITest.tap("talk-talk", in: app)
    AssistantUITest.tap("talk-capture-done", in: app)
    LocalDataUITest.element("talk-choosing", in: app)
    let speak = app.buttons.matching(
      NSPredicate(format: "identifier MATCHES %@", "expansion-candidate-[0-9A-F-]{36}-speak")
    ).firstMatch
    XCTAssertTrue(speak.waitForExistence(timeout: AssistantUITest.timeout), "No wording offered")
    speak.tap()

    AssistantUITest.tap("talk-said-copy", in: app)
    XCTAssertTrue(
      AssistantUITest.labelled("Copied", in: app)
        .waitForExistence(timeout: AssistantUITest.timeout))
  }

  // MARK: E2E-14

  @MainActor
  func testEndKeepsNoPartnerLineInHistory() {
    let app = endAConversation(store: "e2e14-lines")
    openTheOnlyConversation(in: app)
    XCTAssertTrue(AssistantUITest.labelled("Yes.", in: app).exists, "The user's answer is kept")
    for line in Self.partnerLines {
      XCTAssertFalse(AssistantUITest.labelled(line, in: app).exists, "\(line) was kept")
    }
  }

  @MainActor
  func testEndStoresASummary() {
    let app = endAConversation(store: "e2e14-summary")
    openTheOnlyConversation(in: app)
    LocalDataUITest.element("history-summary", in: app)
  }

  // MARK: E2E-15

  @MainActor
  func testTheIndicatorFollowsEveryListeningState() {
    let app = AssistantUITest.launch(
      store: "e2e15-states",
      [
        "VOCALIS_UITEST_TTS_SPEECH_MS": "30000",
        "VOCALIS_UITEST_HEARD": Self.question,
        "VOCALIS_UITEST_READING": "asked",
      ])
    assertStatus(contains: "Not listening", in: app)
    AssistantUITest.tap("talk-start", in: app)
    assertStatus(contains: ". Listening.", in: app)
    AssistantUITest.tap("talk-pause", in: app)
    assertStatus(contains: "Paused", in: app)
    AssistantUITest.tap("talk-resume", in: app)
    assertStatus(contains: ". Listening.", in: app)
    AssistantUITest.tap("talk-talk", in: app)
    assertStatus(contains: "Listening to you", in: app)
    // The scripted answer comes back as the user's own words, to speak.
    AssistantUITest.tap("talk-capture-done", in: app)
    AssistantUITest.tap("talk-own-words-speak", in: app)
    assertStatus(contains: "Vocalis is speaking", in: app)
    AssistantUITest.tap("output-stop", in: app)
    assertStatus(contains: ". Listening.", in: app)
    AssistantUITest.end(in: app)
    assertStatus(contains: "Not listening", in: app)
  }

  @MainActor
  func testNothingRestartsAPausedConversationAndBackgroundStopsIt() {
    let app = AssistantUITest.launch(
      store: "e2e15-background",
      ["VOCALIS_UITEST_HEARD": Self.question, "VOCALIS_UITEST_READING": "asked"])
    AssistantUITest.tap("talk-start", in: app)
    AssistantUITest.tap("talk-pause", in: app)
    AssistantUITest.tap("talk-answer-yes", in: app)
    assertStaysPaused(in: app)

    AssistantUITest.tap("talk-resume", in: app)
    assertStatus(contains: ". Listening.", in: app)
    XCUIDevice.shared.press(.home)
    XCTAssertTrue(
      app.wait(for: .runningBackground, timeout: AssistantUITest.timeout)
        || app.state == .runningBackgroundSuspended, "The app stayed in front")
    app.activate()
    assertStaysPaused(in: app)
  }

  // MARK: Helpers

  @MainActor
  private func assertStatus(
    contains text: String, in app: XCUIApplication, line: UInt = #line
  ) {
    let status = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier == 'talk-status' AND label CONTAINS %@", text))
    XCTAssertTrue(
      status.firstMatch.waitForExistence(timeout: AssistantUITest.timeout),
      "The status never said \(text)", line: line)
  }

  /// Waits a moment: a restart would replace Resume with Pause.
  @MainActor
  private func assertStaysPaused(in app: XCUIApplication, line: UInt = #line) {
    assertStatus(contains: "Paused", in: app, line: line)
    XCTAssertFalse(
      app.buttons["talk-pause"].waitForExistence(timeout: 3), "Listening restarted", line: line)
    XCTAssertTrue(app.buttons["talk-resume"].exists, line: line)
  }

  /// Four partner lines, so a summary is due, and one answer of the user.
  @MainActor
  private func endAConversation(store: String) -> XCUIApplication {
    let app = AssistantUITest.launch(
      store: store,
      [
        "VOCALIS_UITEST_HEARD": Self.partnerLines.joined(separator: "|"),
        "VOCALIS_UITEST_READING": "asked",
      ])
    AssistantUITest.tap("talk-start", in: app)
    AssistantUITest.tap("talk-answer-yes", in: app)
    AssistantUITest.end(in: app)
    return app
  }

  @MainActor
  private func openTheOnlyConversation(in app: XCUIApplication) {
    LocalDataUITest.open(.history, in: app)
    let rows = AssistantUITest.identified(prefix: Self.conversationPrefix, in: app)
    XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: AssistantUITest.timeout))
    rows.firstMatch.tap()
    LocalDataUITest.element("history-detail", in: app)
  }
}
