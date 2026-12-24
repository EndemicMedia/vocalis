import XCTest

/// Quick mode with the scripted fake judge (`17` section 7, `20` Talk screen).
///
/// The fake expansion service gives the wordings and `VOCALIS_UITEST_JUDGE`
/// scripts the verdict, so no model runs. A turn is opened by typing, which is
/// the touch case of Quick.
final class E2E05QuickModeTests: XCTestCase {
  private static let judgeKey = "VOCALIS_UITEST_JUDGE"
  private static let optionsID = "talk-options"
  private static let quickOptionID = "talk-mode-option-quick"
  private static let liveOptionID = "talk-mode-option-live"
  private static let countdownID = "talk-countdown"
  private static let choosingID = "talk-choosing"
  private static let firstWording = V4UITestExpansion.happyCandidateTexts[0]

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  private func launch(store: String, judge: String?) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    var environment = V4UITestSupport.environment(
      store: store, resetting: true, script: [V4UITestExpansion.happyFragmentID],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)
    if let judge { environment[Self.judgeKey] = judge }
    app.launchEnvironment = environment
    app.launch()
    V4UITestSupport.assertMounted(in: app)
    return app
  }

  @MainActor
  private func turnOnQuick(in app: XCUIApplication) {
    LocalDataUITest.tap(Self.optionsID, in: app)
    V4UITestSupport.scroll(to: Self.quickOptionID, in: app)
    LocalDataUITest.tap(Self.quickOptionID, in: app)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    LocalDataUITest.tap("panel-close", in: app)
  }

  /// Fails if `identifier` shows up within `seconds`. A negative check has to
  /// wait: the Quick delay is three seconds.
  @MainActor
  private func assertStaysAbsent(
    _ identifier: String, in app: XCUIApplication, for seconds: TimeInterval = 4.5,
    file: StaticString = #filePath, line: UInt = #line
  ) {
    let element = app.descendants(matching: .any).matching(identifier: identifier).element(
      boundBy: 0)
    let appeared = expectation(
      for: NSPredicate(format: "exists == true"), evaluatedWith: element)
    appeared.isInverted = true
    wait(for: [appeared], timeout: seconds)
  }

  @MainActor
  private func answerTyped(in app: XCUIApplication) {
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
  }

  @MainActor
  func testQuickShowsTheSentenceThenSpeaksAfterTheCountdown() {
    let app = launch(store: "e2e05-quick-faithful", judge: "faithful")
    turnOnQuick(in: app)
    answerTyped(in: app)

    // The sentence is on screen, with a way to stop it, before any audio:
    // while the countdown card is there, nothing is speaking yet.
    LocalDataUITest.element(Self.countdownID, in: app, timeout: 10)
    XCTAssertTrue(app.staticTexts[Self.firstWording].exists, "sentence shown before it is spoken")
    XCTAssertTrue(
      app.buttons["talk-countdown-cancel"].exists
        || app.descendants(matching: .any)["talk-countdown-cancel"].exists)
    XCTAssertFalse(app.descendants(matching: .any)[ExpansionUIIdentifier.outputStatus].exists)

    // Nobody touches the screen: it is spoken after the wait.
    V4UITestSupport.assertSpeaking(in: app)
    XCTAssertTrue(app.staticTexts[Self.firstWording].exists)
  }

  @MainActor
  func testATouchStopsTheCountdownAndNothingIsSpoken() {
    let app = launch(store: "e2e05-quick-touch", judge: "faithful")
    turnOnQuick(in: app)
    answerTyped(in: app)
    LocalDataUITest.element(Self.countdownID, in: app, timeout: 10)
    LocalDataUITest.tap("talk-countdown-cancel", in: app)
    LocalDataUITest.element(Self.choosingID, in: app)
    LocalDataUITest.assertAbsent(Self.countdownID, in: app)
    assertStaysAbsent(ExpansionUIIdentifier.outputStatus, in: app)
  }

  @MainActor
  func testAJudgeThatDisagreesShowsTheChoicesAndSpeaksNothing() {
    let app = launch(store: "e2e05-quick-unfaithful", judge: "unfaithful")
    turnOnQuick(in: app)
    answerTyped(in: app)
    LocalDataUITest.element(Self.choosingID, in: app, timeout: 10)
    LocalDataUITest.assertAbsent(Self.countdownID, in: app)
    // Longer than the Quick delay: still nothing is spoken.
    assertStaysAbsent(ExpansionUIIdentifier.outputStatus, in: app)
  }

  @MainActor
  func testAJudgeThatIsNotSureShowsTheChoicesAndSpeaksNothing() {
    let app = launch(store: "e2e05-quick-unsure", judge: "unsure")
    turnOnQuick(in: app)
    answerTyped(in: app)
    LocalDataUITest.element(Self.choosingID, in: app, timeout: 10)
    assertStaysAbsent(ExpansionUIIdentifier.outputStatus, in: app)
  }

  @MainActor
  func testWithoutAJudgeQuickAndLiveAreNotOffered() {
    for (store, judge) in [("e2e05-no-judge", nil), ("e2e05-judge-unavailable", "unavailable")] {
      let app = launch(store: store, judge: judge)
      LocalDataUITest.tap(Self.optionsID, in: app)
      LocalDataUITest.assertAbsent(Self.quickOptionID, in: app, timeout: 1)
      LocalDataUITest.assertAbsent(Self.liveOptionID, in: app, timeout: 1)
      app.terminate()
    }
  }

  @MainActor
  func testLiveStaysOffUntilItIsTurnedOnInSettings() {
    let app = launch(store: "e2e05-live-hidden", judge: "faithful")
    LocalDataUITest.tap(Self.optionsID, in: app)
    LocalDataUITest.element(Self.quickOptionID, in: app)
    LocalDataUITest.assertAbsent(Self.liveOptionID, in: app, timeout: 1)
  }
}
