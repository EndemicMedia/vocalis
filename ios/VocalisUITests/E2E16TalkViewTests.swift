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

  /// D8: in Focus the user's own words are one tap from speech, though another
  /// wording is the large one.
  @MainActor
  func testOwnWordsAreOneTapFromSpeechInFocus() {
    let app = launch(resetting: true, script: "en-everyday-water")
    tap("talk-start", in: app)
    openViewPanel(in: app)
    tap("talk-view-focus", in: app)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    tap("panel-close", in: app)
    LocalDataUITest.element("talk-your-turn", in: app, timeout: Self.timeout)
    for id in ["talk-asked", "talk-asked-not-for-me", "talk-show-said", "talk-answer-yes"] {
      XCTAssertTrue(app.descendants(matching: .any)[id].exists, "\(id) is missing")
    }
    tap("talk-type", in: app)
    V4UITestSupport.typeFragment(Self.draft, in: app)
    tap(ExpansionUIIdentifier.submit, in: app)
    LocalDataUITest.element("talk-choosing", in: app, timeout: Self.timeout)
    XCTAssertTrue(app.descendants(matching: .any)["talk-focus-sentence"].exists)
    XCTAssertTrue(app.descendants(matching: .any)["talk-focus-swap"].exists)

    V4UITestSupport.scroll(to: "talk-own-words-speak", in: app)
    tap("talk-own-words-speak", in: app)
    LocalDataUITest.element("talk-said", in: app, timeout: Self.timeout)
    let spoken = app.descendants(matching: .any)[ExpansionUIIdentifier.outputText]
    XCTAssertEqual(spoken.firstMatch.label, Self.draft)
  }

  /// The far half says only what was said, takes no touches, and leaves the
  /// dock and Urgent usable in both orientations and at the largest text.
  @MainActor
  func testFaceToFaceShowsTheOtherPersonOnlyWhatWasSaid() {
    XCUIDevice.shared.orientation = .portrait
    defer { XCUIDevice.shared.orientation = .portrait }
    let app = launch(resetting: true, script: "en-everyday-water")
    tap("talk-start", in: app)
    openViewPanel(in: app)
    tap("talk-view-facetoface", in: app)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    tap("panel-close", in: app)

    let panel = app.descendants(matching: .any)["talk-partner-panel"]
    let partner = app.descendants(matching: .any)["talk-partner-text"]
    XCTAssertTrue(panel.waitForExistence(timeout: Self.timeout))
    // XCUITest calls static text hittable whatever takes touches, so look for controls.
    XCTAssertEqual(panel.descendants(matching: .button).count, 0)

    tap("talk-type", in: app)
    V4UITestSupport.typeFragment(Self.draft, in: app)
    tap(ExpansionUIIdentifier.submit, in: app)
    LocalDataUITest.element("talk-choosing", in: app, timeout: Self.timeout)
    XCTAssertEqual(partner.value as? String, "Give me a moment. I am choosing my words.")

    V4UITestSupport.scroll(to: "talk-own-words-speak", in: app)
    tap("talk-own-words-speak", in: app)
    LocalDataUITest.element("talk-said", in: app, timeout: Self.timeout)
    XCTAssertEqual(partner.value as? String, Self.draft)

    assertControlsAreUsable(in: app)
    XCUIDevice.shared.orientation = .landscapeLeft
    assertControlsAreUsable(in: app)
    XCUIDevice.shared.orientation = .portrait

    app.terminate()
    let large = launch(
      resetting: false,
      arguments: [
        "-UIPreferredContentSizeCategoryName", ShellUITestIdentifiers.dynamicTypeLargestCategory,
      ])
    tap("talk-start", in: large)
    XCTAssertTrue(large.descendants(matching: .any)["talk-partner-panel"].exists)
    assertControlsAreUsable(in: large)
  }

  @MainActor
  func testShowLargeInFaceToFaceEndsWithItsConversation() {
    let app = launch(resetting: true)
    tap("talk-start", in: app)
    openViewPanel(in: app)
    tap("talk-view-facetoface", in: app)
    V4UITestSupport.scroll(to: "panel-close", in: app)
    tap("panel-close", in: app)
    let partner = app.descendants(matching: .any)["talk-partner-text"]

    V4UITestSupport.scroll(to: "talk-type", in: app)
    tap("talk-type", in: app)
    V4UITestSupport.typeFragment(Self.draft, in: app)
    tap(ExpansionUIIdentifier.submit, in: app)
    LocalDataUITest.element("talk-choosing", in: app, timeout: Self.timeout)
    V4UITestSupport.scroll(to: "talk-own-words-speak", in: app)
    tap("talk-own-words-speak", in: app)
    LocalDataUITest.element("talk-said", in: app, timeout: Self.timeout)
    V4UITestSupport.scroll(to: "talk-show-large", in: app)
    tap("talk-show-large", in: app)
    XCTAssertEqual(partner.value as? String, Self.draft)

    for id in ["talk-end", "talk-end-confirm", "talk-ended-done"] {
      V4UITestSupport.scroll(to: id, in: app)
      tap(id, in: app)
    }
    XCTAssertTrue(app.buttons["talk-start"].waitForExistence(timeout: Self.timeout))
    XCTAssertEqual(partner.value as? String, "This side is for you.")
  }

  /// Focus and Face to face: the large wording and its Speak are on screen as
  /// they appear, above the dock, at the default and the largest ordinary text.
  @MainActor
  func testLargeWordingAndSpeakNeedNoScrollingInFocus() {
    assertNoScrollingToSpeak(in: "focus")
  }

  @MainActor
  func testLargeWordingAndSpeakNeedNoScrollingInFaceToFace() {
    assertNoScrollingToSpeak(in: "facetoface")
  }

  @MainActor
  private func assertNoScrollingToSpeak(in view: String) {
    defer { XCUIDevice.shared.orientation = .portrait }
    continueAfterFailure = true
    for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryXXXL"] {
      XCUIDevice.shared.orientation = .portrait
      let app = launch(
        resetting: true, script: "en-everyday-water",
        arguments: ["-UIPreferredContentSizeCategoryName", size])
      tap("talk-start", in: app)
      openViewPanel(in: app)
      tap("talk-view-\(view)", in: app)
      V4UITestSupport.scroll(to: "panel-close", in: app)
      tap("panel-close", in: app)
      V4UITestSupport.scroll(to: "talk-type", in: app)
      tap("talk-type", in: app)
      V4UITestSupport.typeFragment(Self.draft, in: app)
      tap(ExpansionUIIdentifier.submit, in: app)
      LocalDataUITest.element("talk-choosing", in: app, timeout: Self.timeout)
      for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
        XCUIDevice.shared.orientation = orientation
        let name = "\(view) \(size) \(orientation.isLandscape ? "landscape" : "portrait")"
        assertLargeWordingIsOnScreen(in: app, name)
      }
      app.terminate()
    }
  }

  @MainActor
  private func assertLargeWordingIsOnScreen(in app: XCUIApplication, _ name: String) {
    let large = app.descendants(matching: .any)["talk-focus-sentence"]
    XCTAssertTrue(large.waitForExistence(timeout: Self.timeout), name)
    let speak = large.buttons.matching(NSPredicate(format: "label == %@", "Speak")).firstMatch
    let sentence = large.staticTexts.firstMatch
    let dockTop = app.buttons["talk-type"].frame.minY
    let partner = app.descendants(matching: .any)["talk-partner-panel"]
    let top = partner.exists ? partner.frame.maxY : 0
    // Rotation takes a moment to settle.
    _ = XCTWaiter.wait(
      for: [expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: speak)],
      timeout: Self.timeout)
    XCTAssertTrue(speak.isHittable, "Speak is not hittable: \(name) \(speak.label) \(speak.frame)")
    XCTAssertLessThanOrEqual(speak.frame.maxY, dockTop, "Speak is under the dock: \(name)")
    XCTAssertGreaterThanOrEqual(sentence.frame.minY, top, "Sentence is cut off: \(name)")
  }

  @MainActor
  private func assertControlsAreUsable(in app: XCUIApplication) {
    XCTAssertTrue(app.buttons["urgent-button"].isHittable, "Urgent is covered")
    XCTAssertTrue(app.buttons["output-stop"].isHittable, "Stop voice is covered")
    V4UITestSupport.scroll(to: "talk-type", in: app)
    XCTAssertTrue(app.buttons["talk-type"].isHittable, "The dock cannot be reached")
  }

  @MainActor
  private func launch(
    resetting: Bool, script: String = "", arguments: [String] = []
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument] + arguments
    var environment = V3UITestSupport.environment(store: Self.store, resetting: resetting)
    environment["VOCALIS_UITEST_PARTNER_SAYS"] = Self.question
    environment["VOCALIS_UITEST_EXPANSION_SCRIPT"] = script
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
