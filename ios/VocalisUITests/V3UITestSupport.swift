import XCTest

/// Pinned TTS launch environment for V3 UI tests (V3-T11).
///
/// Mirrors `UITestTTSConfiguration` in `VocalisTestSupport`. `VocalisUITests`
/// links no package product (A0-owned `project.yml`), so the key names, voice
/// fixtures and frozen `TTSError` codes are pinned as literals here;
/// `VocalisTestSupportTests` pins the same values on the package side, so a
/// drift breaks a unit test instead of silently doing nothing in a UI test.
///
/// The app's test composition must read these keys and build the TTS fakes
/// from them (A0 wiring request in the V3-T11 handoff). With none set, the
/// fakes keep their defaults: every fixture voice, zero latency, no failure.
enum V3UITestTTS {
  /// Voice fixture selection accepted by ``voicesKey``.
  enum VoiceFixture: String, CaseIterable, Sendable {
    case all
    case englishOnly
    case portugueseOnly
    case empty
  }

  /// Frozen `TTSError/code` values accepted by the failure keys.
  enum FailureCode: String, CaseIterable, Sendable {
    case emptyText = "empty-text"
    case textTooLong = "text-too-long"
    case invalidRate = "invalid-rate"
    case invalidPitch = "invalid-pitch"
    case nothingToReplay = "nothing-to-replay"
    case voiceUnavailable = "voice-unavailable"
    case synthesisFailed = "synthesis-failed"
    case audioUnavailable = "audio-unavailable"
  }

  static let voicesKey = "VOCALIS_UITEST_TTS_VOICES"
  static let speechDurationKey = "VOCALIS_UITEST_TTS_SPEECH_MS"
  static let speakFailureKey = "VOCALIS_UITEST_TTS_SPEAK_FAILURE"
  static let replayFailureKey = "VOCALIS_UITEST_TTS_REPLAY_FAILURE"

  /// Every key the app-side test composition reads.
  static var allKeys: [String] {
    [voicesKey, speechDurationKey, speakFailureKey, replayFailureKey]
  }
}

/// Accessibility identifiers of the output card, pinned from
/// `OutputCardAccessibilityID` (V3-T04, A1-owned `VocalisDesignSystem`).
///
/// E2E-03 finds the card and its controls only through these values. The
/// spoken text stays on the card while speaking and after a failure
/// (NFR-034), so the text identifier must exist in every non-initial state.
enum OutputCardUIIdentifier {
  /// Card container.
  static let card = "output-card"

  /// Visible status text and icon.
  static let status = "output-status"

  /// Spoken text, or the empty-state prompt before the first utterance.
  static let text = "output-text"

  /// Inline error text after a failure.
  static let error = "output-error"

  /// Stop control.
  static let stop = "output-stop"

  /// Replay control; also retries after a failure.
  static let replay = "output-replay"

  /// Every identifier the mounted output card must expose for E2E-03.
  static var all: [String] {
    [card, status, text, error, stop, replay]
  }
}

/// English output-card copy pinned from `OutputCardStrings` (V3-T04) for
/// label assertions. pt-BR runs assert the identifier and not this literal.
enum OutputCardUIText {
  static let readyStatus = "Ready to speak"
  static let speakingStatus = "Speaking"
  static let pausedStatus = "Paused"
  static let failedStatus = "Could not speak"
  static let stopAction = "Stop"
  static let replayAction = "Replay"
  static let retryAction = "Try again"
}

/// Phrase bank identifiers E2E-03 drives, pinned from
/// `PhrasesAccessibilityID` (V2-T08) because `VocalisUITests` links no
/// package product.
enum PhrasesUIIdentifier {
  static let add = "phrases-add"
  static let form = "phrases-form"
  static let formText = "phrases-form-text"
  static let formSave = "phrases-form-save"
  static let list = "phrases-list"
  static let empty = "phrases-empty"
  static let speakSheet = "phrases-speak-sheet"
  static let speakDone = "phrases-speak-done"
}

/// History row action suffixes of the V3 history UI (V3-T09), combined with
/// an entry ID through ``V3UITestSupport/historyRowAction(_:entryID:)``.
enum HistoryRowActionUI {
  static let speak = "speak"
  static let savePhrase = "save-phrase"
  static let delete = "delete"
}

/// Launch configuration, element helpers and accessibility smoke assertions
/// for the V3 output, TTS controls and history actions (V3-T11).
///
/// Extends `LocalDataUITest` with the V3 TTS environment. These helpers are
/// used by E2E-03 once the output card is mounted and the TTS fakes are wired;
/// the V3 runner (`scripts/e2e/run-v3-e2e.sh`) refuses to run the E2E gate
/// before then instead of skipping silently.
@MainActor
enum V3UITestSupport {
  static let timeout: TimeInterval = 5
  static let launchTimeout: TimeInterval = 15

  /// Primary controls are at least 56 pt (V3-T04).
  static let primaryTouchTarget: CGFloat = 56

  // MARK: Launch

  /// Launches the app in test mode with the V2 store seeds and the V3 TTS
  /// environment.
  ///
  /// - Parameters:
  ///   - store: UI-test store name, unique per test.
  ///   - resetting: `true` for a first launch that starts from the seeds.
  ///   - voices: Installed voice fixture.
  ///   - speechMilliseconds: Fake playback duration; a long value keeps the
  ///     card in the speaking state until stop or replay.
  ///   - speakFailure: One-shot failure for the next speak.
  ///   - replayFailure: One-shot failure for the next replay.
  ///   - historySeed: JSON `[HistoryEntry]` seed, or `nil`.
  ///   - settingsSeed: JSON `AppSettings` seed, or `nil`.
  static func launch(
    store: String,
    resetting: Bool,
    voices: V3UITestTTS.VoiceFixture = .all,
    speechMilliseconds: Int = 0,
    speakFailure: V3UITestTTS.FailureCode? = nil,
    replayFailure: V3UITestTTS.FailureCode? = nil,
    historySeed: String? = nil,
    settingsSeed: String? = nil
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    app.launchEnvironment = environment(
      store: store,
      resetting: resetting,
      voices: voices,
      speechMilliseconds: speechMilliseconds,
      speakFailure: speakFailure,
      replayFailure: replayFailure,
      historySeed: historySeed,
      settingsSeed: settingsSeed
    )
    app.launch()
    return app
  }

  /// Terminates `app` and launches it again against the same persisted store
  /// and TTS fixture, with no seeds and no scripted failure.
  static func relaunch(
    _ app: XCUIApplication,
    store: String,
    voices: V3UITestTTS.VoiceFixture = .all,
    speechMilliseconds: Int = 0
  ) {
    app.terminate()
    app.launchEnvironment = environment(
      store: store,
      resetting: false,
      voices: voices,
      speechMilliseconds: speechMilliseconds
    )
    app.launch()
  }

  /// Launch environment for one V3 UI-test launch.
  static func environment(
    store: String,
    resetting: Bool,
    voices: V3UITestTTS.VoiceFixture = .all,
    speechMilliseconds: Int = 0,
    speakFailure: V3UITestTTS.FailureCode? = nil,
    replayFailure: V3UITestTTS.FailureCode? = nil,
    historySeed: String? = nil,
    settingsSeed: String? = nil
  ) -> [String: String] {
    var environment = LocalDataUITest.environment(
      store: store, resetting: resetting, historySeed: historySeed, settingsSeed: settingsSeed)
    environment[V3UITestTTS.voicesKey] = voices.rawValue
    environment[V3UITestTTS.speechDurationKey] = String(speechMilliseconds)
    if let speakFailure {
      environment[V3UITestTTS.speakFailureKey] = speakFailure.rawValue
    }
    if let replayFailure {
      environment[V3UITestTTS.replayFailureKey] = replayFailure.rawValue
    }
    return environment
  }

  // MARK: Output card

  /// The unique output card.
  ///
  /// The speech sheet is the exposed container on iOS 27.3: SwiftUI flattens
  /// the card's own `output-card` container identifier into its parent, so the
  /// sheet identifier (`phrases-speak-sheet`) is the stable hook. The card's
  /// `output-status`, `output-text`, `output-stop` and `output-replay` children
  /// remain assertable.
  static func outputCard(in app: XCUIApplication) -> XCUIElement {
    LocalDataUITest.element(
      PhrasesUIIdentifier.speakSheet, in: app, timeout: launchTimeout)
  }

  /// Asserts the card is mounted and its status, text, stop and replay
  /// elements are all present.
  static func assertOutputCardMounted(in app: XCUIApplication) {
    outputCard(in: app)
    for identifier in OutputCardUIIdentifier.all
    where identifier != OutputCardUIIdentifier.card && identifier != OutputCardUIIdentifier.error {
      LocalDataUITest.element(identifier, in: app)
    }
  }

  /// Asserts the status element eventually shows `text` (the visible status is
  /// the VoiceOver label, never a color-only change).
  static func assertStatus(
    _ text: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let status = LocalDataUITest.element(
      OutputCardUIIdentifier.status, in: app, timeout: timeout, file: file, line: line)
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label == %@", text), object: status)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Unexpected output status: expected '\(text)', got '\(status.label)'",
      file: file,
      line: line
    )
  }

  /// Asserts the speaking state with its visible text.
  static func assertSpeaking(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertStatus(OutputCardUIText.speakingStatus, in: app, file: file, line: line)
  }

  /// Asserts the paused state: nothing plays and the text stays readable.
  static func assertPaused(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertStatus(OutputCardUIText.pausedStatus, in: app, file: file, line: line)
  }

  /// Asserts the failure fallback: status text, inline content-free error and
  /// the spoken text all stay visible, with retry reachable.
  static func assertFailureFallback(
    spokenText: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    assertStatus(OutputCardUIText.failedStatus, in: app, file: file, line: line)
    LocalDataUITest.element(OutputCardUIIdentifier.error, in: app, file: file, line: line)
    assertSpokenText(spokenText, in: app, file: file, line: line)
    LocalDataUITest.assertTouchTarget(
      OutputCardUIIdentifier.replay, in: app, minimum: primaryTouchTarget, file: file, line: line)
    XCTAssertEqual(
      LocalDataUITest.element(
        OutputCardUIIdentifier.replay, in: app, file: file, line: line
      ).label,
      OutputCardUIText.retryAction,
      "Replay control must retry after a failure",
      file: file,
      line: line
    )
  }

  /// Asserts the spoken text is visible as text (hearing accessibility).
  static func assertSpokenText(
    _ text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let spoken = LocalDataUITest.element(
      OutputCardUIIdentifier.text, in: app, file: file, line: line)
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label == %@", text), object: spoken)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected output text '\(text)', got '\(spoken.label)'",
      file: file,
      line: line
    )
  }

  /// Asserts stop and replay are hittable, labeled and at least 56 pt.
  static func assertPrimaryControlsAccessible(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    for identifier in [OutputCardUIIdentifier.stop, OutputCardUIIdentifier.replay] {
      LocalDataUITest.assertTouchTarget(
        identifier, in: app, minimum: primaryTouchTarget, file: file, line: line)
      LocalDataUITest.assertNonEmptyLabel(identifier, in: app, file: file, line: line)
    }
  }

  /// Asserts the card is not mounted.
  static func assertNoOutputCard(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    XCTAssertEqual(
      app.descendants(matching: .any).matching(identifier: OutputCardUIIdentifier.card).count,
      0,
      "Expected no output card",
      file: file,
      line: line
    )
  }

  // MARK: Phrase bank

  /// Identifier of the phrase row with `id`.
  static func phraseRow(_ id: String) -> String {
    "phrases-row-\(id)"
  }

  /// Asserts exactly one history row exists and contains `text`.
  ///
  /// Rows are created with fresh store-assigned IDs, so match the row
  /// identifier shape, not a fixed UUID.
  static func assertExactlyOneHistoryRow(
    containing text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.openSinglePhrases(in: app)
    let rows = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier MATCHES %@", "history-row-[0-9A-Fa-f-]{36}")
    )
    XCTAssertEqual(rows.count, 1, "expected exactly one history row", file: file, line: line)
    let row = rows.firstMatch
    XCTAssertTrue(
      row.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists,
      "expected '\(text)' inside the history row",
      file: file,
      line: line
    )
  }

  /// Closes the speak sheet. The toolbar Done button is exposed twice (a
  /// wrapper and the button), so tap the first button match instead of the
  /// unique-element helper.
  static func dismissSpeakSheet(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let done = app.buttons[PhrasesUIIdentifier.speakDone].firstMatch
    XCTAssertTrue(done.waitForExistence(timeout: timeout), "Done not found", file: file, line: line)
    done.tap()
  }

  /// Asserts a phrase with `text` exists anywhere in the phrases list.
  static func assertPhraseText(
    _ text: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let predicate = NSPredicate(format: "label == %@", text)
    let element = app.descendants(matching: .any).matching(predicate).firstMatch
    let exists = element.waitForExistence(timeout: timeout)
    if !exists {
      print("TREE-DUMP after missing phrase text '\(text)':\n\(app.debugDescription)")
    }
    XCTAssertTrue(
      exists,
      "expected phrase text '\(text)' in the phrases list",
      file: file,
      line: line
    )
  }

  /// Speak trigger of a phrase row (the row summary button).
  static func phraseSpeak(_ id: String) -> String {
    "phrases-row-\(id)-speak"
  }

  /// Adds a phrase through the phrase form and returns once it is listed.
  static func addPhrase(
    _ text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.tap(PhrasesUIIdentifier.add, in: app, file: file, line: line)
    LocalDataUITest.element(PhrasesUIIdentifier.form, in: app, file: file, line: line)
    LocalDataUITest.type(
      text, into: PhrasesUIIdentifier.formText, in: app, file: file, line: line)
    LocalDataUITest.tap(PhrasesUIIdentifier.formSave, in: app, file: file, line: line)
    LocalDataUITest.element(PhrasesUIIdentifier.list, in: app, file: file, line: line)
  }

  // MARK: History actions

  /// Identifier of the `index`-th history entry a fake history repository
  /// records in a run (`LocalDataFixtures/historyID(_:)`, namespace `H`).
  static func historyEntryID(_ index: UInt64) -> String {
    let digits = String(index)
    return "48000000-0000-0000-0000-"
      + String(repeating: "0", count: max(0, 12 - digits.count)) + digits
  }

  /// Container of the history row with `entryID`.
  static func historyRow(_ entryID: String) -> String {
    "history-row-\(entryID)"
  }

  /// Identifier of a V3 history row action. `action` is the A1 suffix, for
  /// example `speak`, `save-phrase` or `delete`.
  static func historyRowAction(_ action: String, entryID: String) -> String {
    "history-row-\(entryID)-\(action)"
  }

  /// Asserts `text` is visible inside the container `identifier`.
  static func assertText(
    _ text: String,
    inside identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let container = LocalDataUITest.element(identifier, in: app, file: file, line: line)
    XCTAssertTrue(
      container.staticTexts[text].waitForExistence(timeout: timeout),
      "Expected text '\(text)' inside '\(identifier)'",
      file: file,
      line: line
    )
  }

  /// Asserts a history row action is a real, labeled touch target.
  static func assertHistoryActionAccessible(
    _ identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    LocalDataUITest.assertTouchTarget(
      identifier, in: app, minimum: LocalDataUITest.minimumTouchTarget, file: file, line: line)
    LocalDataUITest.assertNonEmptyLabel(identifier, in: app, file: file, line: line)
  }
}
