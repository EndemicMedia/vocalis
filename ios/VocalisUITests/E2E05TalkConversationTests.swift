import XCTest

/// E2E-05: the one-tap answers, and the conversation that is saved.
///
/// `VocalisUITests` links no package product, so the identifiers and launch
/// keys are literals, as in the other support files. The partner and the
/// microphone are scripted per launch through `UITestSpeechConfiguration`.
final class E2E05TalkConversationTests: XCTestCase {
  private enum ID {
    static let start = "talk-start"
    static let yourTurn = "talk-your-turn"
    static let end = "talk-end"
    static let endConfirm = "talk-end-confirm"
    static let yes = "talk-answer-yes"
    static let no = "talk-answer-no"
    static let dontKnow = "talk-answer-dontknow"
    static let moment = "talk-answer-moment"
    static let sayAgain = "talk-answer-sayagain"
    static let conversationRowPrefix = "history-conversation-"
  }

  private static let partnerQuestion = "Do you want some water?"
  private static let timeout: TimeInterval = 8

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  // MARK: One-tap answers

  @MainActor
  func testEveryOneTapAnswerIsOfferedInOrderWhenAQuestionIsOpen() {
    let app = launchAndAskQuestion(store: "e2e05-offered")
    let order = [ID.yes, ID.no, ID.dontKnow, ID.moment, ID.sayAgain]
    for id in order {
      XCTAssertTrue(app.buttons[id].waitForExistence(timeout: Self.timeout), "\(id) is missing")
    }
    let positions = order.map { app.buttons[$0].frame.minY }
    XCTAssertEqual(positions, positions.sorted(), "The answers must keep one order")
  }

  @MainActor
  func testYesIsSpokenWithOneTap() {
    assertOneTap(ID.yes, says: "Yes.", store: "e2e05-yes")
  }

  @MainActor
  func testNoIsSpokenWithOneTap() {
    assertOneTap(ID.no, says: "No.", store: "e2e05-no")
  }

  @MainActor
  func testIDontKnowIsSpokenWithOneTap() {
    assertOneTap(ID.dontKnow, says: "I don't know.", store: "e2e05-dontknow")
  }

  @MainActor
  func testINeedAMomentIsSpokenWithOneTap() {
    assertOneTap(ID.moment, says: "I need a moment.", store: "e2e05-moment")
  }

  @MainActor
  func testSayItAnotherWayIsSpokenWithOneTap() {
    assertOneTap(ID.sayAgain, says: "Can you say that another way?", store: "e2e05-sayagain")
  }

  // MARK: Saved conversations

  @MainActor
  func testListeningThatNeverStartsLeavesNoConversationInHistory() {
    let app = launch(store: "e2e05-empty", microphone: "denied")
    tap(ID.start, in: app)
    tap(ID.end, in: app)
    XCTAssertFalse(
      app.buttons[ID.endConfirm].waitForExistence(timeout: 2),
      "Nothing was said, so there is nothing to confirm")
    LocalDataUITest.open(.history, in: app)
    XCTAssertEqual(conversationRows(in: app).count, 0, "An empty conversation was saved")
  }

  @MainActor
  func testAConversationWithAnAnswerIsSavedOnce() {
    let app = launchAndAskQuestion(store: "e2e05-saved")
    tap(ID.yes, in: app)
    tap(ID.end, in: app)
    tap(ID.endConfirm, in: app)
    LocalDataUITest.open(.history, in: app)
    XCTAssertTrue(
      conversationRows(in: app).firstMatch.waitForExistence(timeout: Self.timeout),
      "The conversation with an answer must be in History")
    XCTAssertEqual(conversationRows(in: app).count, 1)
  }

  // MARK: Helpers

  @MainActor
  private func assertOneTap(_ id: String, says sentence: String, store: String) {
    let app = launchAndAskQuestion(store: store)
    tap(id, in: app)
    let line = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier BEGINSWITH 'talk-line-' AND label CONTAINS %@", sentence))
    XCTAssertTrue(
      line.firstMatch.waitForExistence(timeout: Self.timeout),
      "\"\(sentence)\" was not spoken after one tap")
  }

  @MainActor
  private func launchAndAskQuestion(store: String) -> XCUIApplication {
    let app = launch(store: store, partnerSays: Self.partnerQuestion)
    tap(ID.start, in: app)
    XCTAssertTrue(
      app.descendants(matching: .any)[ID.yourTurn].waitForExistence(timeout: Self.timeout),
      "The question did not open the answer zone")
    return app
  }

  @MainActor
  private func launch(
    store: String, microphone: String? = nil, partnerSays: String? = nil
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V3UITestSupport.environment(store: store, resetting: true)
    environment["VOCALIS_UITEST_SPEECH_READINESS"] = microphone
    environment["VOCALIS_UITEST_PARTNER_SAYS"] = partnerSays
    app.launchEnvironment = environment.compactMapValues { $0 }
    app.launch()
    return app
  }

  @MainActor
  private func tap(_ id: String, in app: XCUIApplication) {
    let button = app.buttons[id]
    XCTAssertTrue(button.waitForExistence(timeout: Self.timeout), "\(id) is missing")
    button.tap()
  }

  private func conversationRows(in app: XCUIApplication) -> XCUIElementQuery {
    app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier BEGINSWITH %@", ID.conversationRowPrefix))
  }
}
