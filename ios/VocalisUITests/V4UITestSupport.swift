import XCTest

/// Accessibility identifiers of the Communicate expansion screen, pinned from
/// `ExpansionAccessibilityID` (V4-T08).
///
/// `VocalisUITests` links no package product (A0-owned `project.yml`), so the
/// identifiers are literals here. `V4UITestPinsTests` in
/// `VocalisTestSupportTests` reads this file and fails when a pinned
/// identifier or fixture literal is missing, so the copies cannot drift
/// silently (`ExpansionAccessibilityIDTests` pins the package side).
enum ExpansionUIIdentifier {
  static let screen = "expansion-screen"
  static let input = "expansion-input"
  static let submit = "expansion-submit"
  static let cancel = "expansion-cancel"
  static let retry = "expansion-retry"
  static let regenerate = "expansion-regenerate"
  static let fragment = "expansion-fragment"
  static let loading = "expansion-loading"
  static let error = "expansion-error"
  static let partialNotice = "expansion-partial"
  static let emptyPrompt = "expansion-empty-prompt"
  static let emptyResult = "expansion-empty-result"
  static let candidates = "expansion-candidates"
  static let singleCandidateNotice = "expansion-single-candidate"
  static let speakingStatus = "expansion-speaking-status"
  static let stopSpeaking = "expansion-stop-speaking"
  static let replaySpeaking = "expansion-replay-speaking"
  static let fallback = "expansion-fallback"
  static let fallbackSpeak = "expansion-fallback-speak"
  static let saveFeedback = "expansion-save-feedback"
  static let saveFeedbackDismiss = "expansion-save-dismiss"
  static let saveError = "expansion-save-error"
  static let historyError = "expansion-history-error"
  static let historyErrorDismiss = "expansion-history-dismiss"
  static let editor = "expansion-editor"
  static let editorText = "expansion-editor-text"
  static let editorSave = "expansion-editor-save"
  static let editorCancel = "expansion-editor-cancel"
  static let editorError = "expansion-editor-error"

  static let candidatePrefix = "expansion-candidate-"

  // The Talk screen (`20`, section 12.2). Speaking uses the output identifiers
  // and "no model" its own; the retired literals above stay pinned.
  static let type = "talk-type"
  static let outputStatus = "output-status"
  static let outputText = "output-text"
  static let outputStop = "output-stop"
  static let outputReplay = "output-replay"
  static let noModel = "talk-no-model"
  static let saidCopy = "talk-said-copy"

  static func candidateMore(_ id: String) -> String { candidate(id) + "-more" }
  static func candidate(_ id: String) -> String { candidatePrefix + id }
  static func candidateSpeak(_ id: String) -> String { candidate(id) + "-speak" }
  static func candidateText(_ id: String) -> String { candidate(id) + "-text" }
  static func candidateEdit(_ id: String) -> String { candidate(id) + "-edit" }
  static func candidateSave(_ id: String) -> String { candidate(id) + "-save" }
  static func candidateAuthorship(_ id: String) -> String { candidate(id) + "-authorship" }

  /// Suffixes every candidate card exposes next to its container.
  static let candidateActionSuffixes = [
    "-speak", "-text", "-edit", "-save", "-authorship", "-copy",
  ]

  /// Predicate matching a candidate card container only (not its children).
  ///
  /// Computed because `NSPredicate` is not `Sendable` and must not be shared
  /// as global mutable state under Swift 6 strict concurrency.
  static var candidateCardPredicate: NSPredicate {
    NSPredicate(format: "identifier MATCHES %@", candidatePrefix + "[0-9A-Fa-f-]{36}")
  }
}

/// English copy of the expansion screen and history row used by label
/// assertions, pinned from `ExpansionStrings`/`HistoryStrings` (V4-T08).
/// Runs assert identifiers first; these literals make a changed label fail
/// loudly instead of silently matching nothing.
enum ExpansionUIText {
  static let authorshipGenerated = "Another way to say it, by Vocalis"
  static let authorshipEdited = "Changed by you"
  static let speaking = "Speaking"
  static let emptyPromptTitle = "Nothing to expand yet"
  static let emptyResultTitle = "No suggestions"
  static let fallbackTitle = "The AI is not available"
  static let saveSaved = "Saved to your phrase bank."
  static let historySourceTyped = "Typed"

  static let errorTimedOut = "No other way was found this time."
  static let errorMalformed = "No other way was found this time."
}

/// Launch-environment values that script the expansion fakes, pinned from
/// `UITestExpansionConfiguration` (V4-T12) and `ExpansionFixtures` (V4-T07).
enum V4UITestExpansion {
  static let scriptKey = "VOCALIS_UITEST_EXPANSION_SCRIPT"
  static let modelKey = "VOCALIS_UITEST_EXPANSION_MODEL"

  static let empty = "empty"
  static let timeout = "timeout"
  static let unavailable = "unavailable"
  static let malformed = "malformed"
  static let generationFailure = "generation-failure"
  static let hang = "hang"

  /// English happy-path fixture (`en-everyday-water`).
  static let happyFragmentID = "en-everyday-water"
  static let happyInput = "I need some water"
  static let happyCandidateIDs = [
    "00000000-0000-0000-0000-000000000101",
    "00000000-0000-0000-0000-000000000102",
    "00000000-0000-0000-0000-000000000103",
  ]
  static let happyCandidateTexts = [
    "I need some water, please.",
    "Could I have some water?",
    "I'd like some water.",
  ]

  /// Partial-malformed fixture (`en-partial-mixed`).
  static let partialFragmentID = "en-partial-mixed"
  static let partialInput = "I need a taxi"
  static let partialCandidateIDs = ["00000000-0000-0000-0000-000000000123"]
  static let partialCandidateTexts = ["I need a taxi, please."]

  /// A fragment long enough to observe loading and cancel.
  static let delayedFragmentID = "en-delayed-station"
}

/// Launch configuration, element helpers and assertions for the expansion
/// E2E flows (E2E-04, 04b, 04c, 04d; V4-T12).
///
/// These helpers drive only pinned accessibility identifiers and label
/// predicates with `XCTNSPredicateExpectation`; no test sleeps. The expansion
/// fakes are scripted per launch through `VOCALIS_UITEST_EXPANSION_SCRIPT`;
/// the app's test composition must read that key (A0 wiring request in the
/// V4-T12 handoff). The V4 runner refuses to run the gate until the screen is
/// mounted and the fakes are wired, instead of skipping silently.
@MainActor
enum V4UITestSupport {
  static let timeout: TimeInterval = 5
  static let launchTimeout: TimeInterval = 15

  /// Long enough that playback never finishes on its own during a flow.
  static let longSpeechMilliseconds = 30_000

  // MARK: Launch

  /// Launches the app in test mode with the V3 TTS environment and a V4
  /// expansion script.
  ///
  /// - Parameters:
  ///   - store: UI-test store name, unique per test.
  ///   - resetting: `true` for a first launch that starts from the seeds.
  ///   - script: Expansion script steps, joined with commas.
  ///   - speechMilliseconds: Fake TTS duration; long keeps the speaking state.
  static func launch(
    store: String,
    resetting: Bool = true,
    script: [String],
    speechMilliseconds: Int = 0
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    app.launchEnvironment = environment(
      store: store, resetting: resetting, script: script,
      speechMilliseconds: speechMilliseconds)
    app.launch()
    return app
  }

  /// Terminates `app` and launches it again against the same persisted store.
  static func relaunch(
    _ app: XCUIApplication,
    store: String,
    script: [String] = [],
    speechMilliseconds: Int = 0
  ) {
    app.terminate()
    app.launchEnvironment = environment(
      store: store, resetting: false, script: script,
      speechMilliseconds: speechMilliseconds)
    app.launch()
  }

  /// Launch environment for one V4 UI-test launch.
  static func environment(
    store: String,
    resetting: Bool,
    script: [String],
    speechMilliseconds: Int = 0
  ) -> [String: String] {
    var environment = V3UITestSupport.environment(
      store: store, resetting: resetting, speechMilliseconds: speechMilliseconds)
    environment[V4UITestExpansion.scriptKey] = script.joined(separator: ",")
    return environment
  }

  // MARK: Screen and input

  /// Asserts the Talk screen is mounted and opens its typing field. The input
  /// and submit controls are the stable anchors.
  static func assertMounted(
    in app: XCUIApplication,
    timeout: TimeInterval = launchTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(
      ExpansionUIIdentifier.type, in: app, timeout: timeout, file: file, line: line)
    let input = app.descendants(matching: .any).matching(identifier: ExpansionUIIdentifier.input)
    if !input.firstMatch.exists {
      LocalDataUITest.tap(ExpansionUIIdentifier.type, in: app, file: file, line: line)
    }
    LocalDataUITest.element(
      ExpansionUIIdentifier.input, in: app, timeout: timeout, file: file, line: line)
    LocalDataUITest.element(
      ExpansionUIIdentifier.submit, in: app, timeout: timeout, file: file, line: line)
  }

  /// Types `text` into the fragment field.
  static func typeFragment(
    _ text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.type(text, into: ExpansionUIIdentifier.input, in: app, file: file, line: line)
  }

  /// Replaces the fragment field content with `text`.
  static func replaceFragment(
    with text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.replaceText(
      in: ExpansionUIIdentifier.input, with: text, in: app, file: file, line: line)
  }

  /// Taps the submit action.
  static func submit(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.submit, in: app, file: file, line: line)
  }

  /// Asserts the submit action is disabled: empty or whitespace input is a
  /// no-op and nothing was requested.
  static func assertSubmitDisabled(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let submit = LocalDataUITest.element(
      ExpansionUIIdentifier.submit, in: app, file: file, line: line)
    XCTAssertFalse(submit.isEnabled, "Submit must be disabled", file: file, line: line)
  }

  /// Taps the cancel action of an in-flight request.
  static func cancel(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.cancel, in: app, file: file, line: line)
  }

  /// Taps the retry action.
  static func retry(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.retry, in: app, file: file, line: line)
  }

  /// Taps the regenerate action.
  static func regenerate(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.regenerate, in: app, file: file, line: line)
  }

  /// Asserts the retry action is visible after a failure, empty result or
  /// cancellation.
  static func assertRetryVisible(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.retry, in: app, file: file, line: line)
  }

  /// Asserts the last fragment is shown verbatim.
  static func assertFragment(
    _ text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertLabel(text, on: ExpansionUIIdentifier.fragment, in: app, file: file, line: line)
  }

  /// Asserts no fragment section is shown.
  static func assertNoFragment(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.assertAbsent(ExpansionUIIdentifier.fragment, in: app, file: file, line: line)
  }

  // MARK: States

  /// Asserts the loading state is visible.
  static func assertLoading(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.loading, in: app, file: file, line: line)
  }

  /// Asserts the error banner contains `text`.
  static func assertError(
    containing text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertLabelContaining(
      text, on: ExpansionUIIdentifier.error, in: app, file: file, line: line)
  }

  /// Asserts the empty prompt is visible.
  static func assertEmptyPrompt(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.emptyPrompt, in: app, file: file, line: line)
  }

  /// Asserts the empty-result state is visible.
  static func assertEmptyResult(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.emptyResult, in: app, file: file, line: line)
  }

  /// Asserts the partial-malformed notice is visible.
  static func assertPartialNotice(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.partialNotice, in: app, file: file, line: line)
  }

  /// Asserts the single-candidate notice is visible.
  static func assertSingleCandidateNotice(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(
      ExpansionUIIdentifier.singleCandidateNotice, in: app, file: file, line: line)
  }

  /// Asserts the loading state is gone.
  static func assertNotLoading(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.assertAbsent(ExpansionUIIdentifier.loading, in: app, file: file, line: line)
  }

  /// Asserts the error banner is gone.
  static func assertNoError(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.assertAbsent(ExpansionUIIdentifier.error, in: app, file: file, line: line)
  }

  // MARK: Fallback

  /// Asserts the "no model" state and the speak-as-typed action are visible.
  static func assertFallback(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.noModel, in: app, file: file, line: line)
    LocalDataUITest.element(ExpansionUIIdentifier.fallbackSpeak, in: app, file: file, line: line)
    LocalDataUITest.assertText(ExpansionUIText.fallbackTitle, in: app, file: file, line: line)
  }

  /// Taps "Speak what I typed" on the fallback panel.
  static func speakTypedText(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.fallbackSpeak, in: app, file: file, line: line)
  }

  // MARK: Candidates

  /// Every candidate card container currently listed.
  static func candidateCards(in app: XCUIApplication) -> XCUIElementQuery {
    app.descendants(matching: .any).matching(ExpansionUIIdentifier.candidateCardPredicate)
  }

  /// Asserts exactly `ids`/`texts` are listed, in order, with their text and
  /// actions.
  static func assertCandidates(
    ids: [String],
    texts: [String],
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(
      ExpansionUIIdentifier.candidates, in: app, timeout: timeout, file: file, line: line)
    XCTAssertEqual(ids.count, texts.count, "Fixture mismatch", file: file, line: line)
    for (id, text) in zip(ids, texts) {
      let card = LocalDataUITest.element(
        ExpansionUIIdentifier.candidate(id), in: app, timeout: timeout, file: file, line: line)
      XCTAssertTrue(
        card.staticTexts[text].waitForExistence(timeout: timeout),
        "Expected candidate text '\(text)' in card \(id)",
        file: file,
        line: line
      )
      LocalDataUITest.element(
        ExpansionUIIdentifier.candidateSpeak(id), in: app, timeout: timeout, file: file, line: line)
      openMore(id, in: app, file: file, line: line)
      LocalDataUITest.element(
        ExpansionUIIdentifier.candidateEdit(id), in: app, timeout: timeout, file: file, line: line)
      LocalDataUITest.element(
        ExpansionUIIdentifier.candidateSave(id), in: app, timeout: timeout, file: file, line: line)
      closeMenu(in: app, waitingFor: ExpansionUIIdentifier.candidateEdit(id))
      LocalDataUITest.element(
        ExpansionUIIdentifier.candidateAuthorship(id), in: app, timeout: timeout, file: file,
        line: line)
    }
    XCTAssertEqual(
      candidateCards(in: app).count,
      ids.count,
      "Expected exactly \(ids.count) candidate cards",
      file: file,
      line: line
    )
  }

  /// Asserts no candidate card is listed.
  ///
  /// Callers first wait for the state that rules candidates out (retry,
  /// error, empty result), so an immediate count is deterministic.
  static func assertNoCandidates(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    XCTAssertEqual(
      candidateCards(in: app).count, 0, "Expected no candidate cards", file: file, line: line)
  }

  /// Asserts the candidate container is not mounted at all.
  static func assertCandidateListAbsent(
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.assertAbsent(
      ExpansionUIIdentifier.candidates, in: app, timeout: timeout, file: file, line: line)
  }

  /// Asserts the authorship badge of `id` reads `label`.
  static func assertAuthorship(
    _ label: String,
    candidateID: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertLabel(
      label, on: ExpansionUIIdentifier.candidateAuthorship(candidateID), in: app, file: file,
      line: line)
  }

  /// The candidate ID of the single listed card, for candidates created at
  /// runtime with a fresh UUID (the manual "speak what I typed" path).
  static func onlyCandidateID(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) -> String {
    let cards = candidateCards(in: app)
    XCTAssertEqual(cards.count, 1, "Expected exactly one candidate card", file: file, line: line)
    let identifier = cards.element(boundBy: 0).identifier
    XCTAssertTrue(
      identifier.hasPrefix(ExpansionUIIdentifier.candidatePrefix),
      "Expected a candidate prefix, got '\(identifier)'",
      file: file,
      line: line
    )
    return String(identifier.dropFirst(ExpansionUIIdentifier.candidatePrefix.count))
  }

  // MARK: Menus and scrolling

  /// Swipes until `identifier` can be tapped: the answer zone scrolls.
  static func scroll(to identifier: String, in app: XCUIApplication) {
    let target = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    guard target.waitForExistence(timeout: timeout) else { return }
    for _ in 0..<3 where !target.isHittable { app.swipeUp() }
    for _ in 0..<6 where !target.isHittable { app.swipeDown() }
  }

  static func openMore(
    _ id: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    scroll(to: ExpansionUIIdentifier.candidateMore(id), in: app)
    LocalDataUITest.tap(
      ExpansionUIIdentifier.candidateMore(id), in: app, file: file, line: line)
  }

  /// Dismisses an open menu with a tap away from it, on the empty part of the title bar
  /// (the status bar above it takes no touches).
  static func closeMenu(in app: XCUIApplication, waitingFor item: String) {
    app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.06)).tap()
    LocalDataUITest.assertAbsent(item, in: app)
  }

  // MARK: Speaking

  /// Taps speak on `id`.
  static func speak(
    _ id: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    scroll(to: ExpansionUIIdentifier.candidateSpeak(id), in: app)
    LocalDataUITest.tap(
      ExpansionUIIdentifier.candidateSpeak(id), in: app, file: file, line: line)
  }

  /// Asserts the speech status line and its stop/replay controls are visible.
  static func assertSpeaking(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(
      ExpansionUIIdentifier.outputStatus, in: app, file: file, line: line)
    LocalDataUITest.assertHittable(
      ExpansionUIIdentifier.outputStop, in: app, file: file, line: line)
    LocalDataUITest.element(
      ExpansionUIIdentifier.outputReplay, in: app, file: file, line: line)
  }

  /// Taps stop and waits until the stop control is disabled again.
  static func stopSpeaking(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.outputStop, in: app, file: file, line: line)
    let stop = LocalDataUITest.element(
      ExpansionUIIdentifier.outputStop, in: app, file: file, line: line)
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == false"), object: stop)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected speech to stop",
      file: file,
      line: line
    )
  }

  // MARK: Editing

  /// Opens the editor of `id` and asserts the sheet is mounted.
  static func beginEditing(
    _ id: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    openMore(id, in: app, file: file, line: line)
    LocalDataUITest.tap(ExpansionUIIdentifier.candidateEdit(id), in: app, file: file, line: line)
    LocalDataUITest.element(ExpansionUIIdentifier.editor, in: app, file: file, line: line)
    LocalDataUITest.element(ExpansionUIIdentifier.editorText, in: app, file: file, line: line)
  }

  /// Replaces the editor draft with `text`.
  static func replaceEditorText(
    with text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.replaceText(
      in: ExpansionUIIdentifier.editorText, with: text, in: app, file: file, line: line)
  }

  /// Saves the editor and waits for the sheet to close.
  static func saveEditor(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(ExpansionUIIdentifier.editorSave, in: app, file: file, line: line)
    LocalDataUITest.assertAbsent(ExpansionUIIdentifier.editor, in: app, file: file, line: line)
  }

  /// Asserts the editor stays open with a validation error.
  static func assertEditorError(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.element(ExpansionUIIdentifier.editor, in: app, file: file, line: line)
    LocalDataUITest.element(ExpansionUIIdentifier.editorError, in: app, file: file, line: line)
  }

  // MARK: History

  /// Opens the History tab.
  static func openHistory(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.open(.history, in: app)
    // Sentences said outside a conversation are grouped by day.
    LocalDataUITest.openSinglePhrases(in: app)
  }

  /// The single history row of a fresh-store run.
  static func historyRow(
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) -> XCUIElement {
    let rows = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier MATCHES %@", "history-row-[0-9A-Fa-f-]{36}"))
    let row = rows.element(boundBy: 0)
    XCTAssertTrue(
      row.waitForExistence(timeout: timeout), "Expected a history row", file: file, line: line)
    XCTAssertEqual(rows.count, 1, "Expected exactly one history row", file: file, line: line)
    return row
  }

  /// Asserts the single history row holds `text` and, when given,
  /// `metadataContains` (source and time line).
  static func assertHistoryEntry(
    containing text: String,
    metadataContains: String? = nil,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let row = historyRow(in: app, file: file, line: line)
    XCTAssertTrue(
      row.staticTexts[text].waitForExistence(timeout: timeout),
      "Expected history text '\(text)'",
      file: file,
      line: line
    )
    if let metadataContains {
      XCTAssertTrue(
        row.staticTexts.matching(
          NSPredicate(format: "label CONTAINS %@", metadataContains)
        ).firstMatch.exists,
        "Expected history metadata containing '\(metadataContains)'",
        file: file,
        line: line
      )
    }
  }

  /// Asserts the single history row does not hold `text`.
  static func assertHistoryDoesNotContain(
    _ text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let row = historyRow(in: app, file: file, line: line)
    XCTAssertFalse(
      row.staticTexts[text].exists,
      "History must not contain '\(text)'",
      file: file,
      line: line
    )
  }

  // MARK: Label predicates

  /// Waits until `identifier` has exactly `label`.
  static func assertLabel(
    _ label: String,
    on identifier: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let element = LocalDataUITest.element(
      identifier, in: app, timeout: timeout, file: file, line: line)
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label == %@", label), object: element)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected '\(identifier)' label '\(label)', got '\(element.label)'",
      file: file,
      line: line
    )
  }

  /// Waits until `identifier`'s label contains `text`.
  static func assertLabelContaining(
    _ text: String,
    on identifier: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let element = LocalDataUITest.element(
      identifier, in: app, timeout: timeout, file: file, line: line)
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected '\(identifier)' label to contain '\(text)', got '\(element.label)'",
      file: file,
      line: line
    )
  }
}
