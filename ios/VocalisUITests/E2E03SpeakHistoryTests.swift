import XCTest

/// E2E-03: tapping a stored phrase speaks it, the output card shows the text
/// and the TTS state, stop/replay work, and exactly one history entry is
/// recorded (V3-T12, FR-011, FR-056, FR-058, FR-063).
///
/// The fake TTS service is selected by the V3 launch environment
/// (``V3UITestSupport``). A long fake speech duration keeps the card in the
/// speaking state until the test stops or replays, so no test waits on
/// playback; every state change is awaited through an element predicate.
final class E2E03SpeakHistoryTests: XCTestCase {
  /// Long enough that playback never finishes on its own during the flow.
  private let longSpeechMilliseconds = 30_000

  private let phraseText = "E2E speak this phrase"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  // MARK: Helpers

  @MainActor
  private func launchWithPhrase(store: String) -> XCUIApplication {
    let app = V3UITestSupport.launch(
      store: store, resetting: true, speechMilliseconds: longSpeechMilliseconds)
    LocalDataUITest.open(.phrases, in: app)
    V3UITestSupport.addPhrase(phraseText, in: app)
    return app
  }

  /// Taps the stored phrase and asserts the card shows the utterance while
  /// speaking.
  @MainActor
  private func speakPhrase(in app: XCUIApplication) {
    LocalDataUITest.tap(V3UITestSupport.phraseRow(LocalDataUITest.firstPhraseID), in: app)
    V3UITestSupport.outputCard(in: app)
    V3UITestSupport.assertSpeaking(in: app)
    V3UITestSupport.assertSpokenText(phraseText, in: app)
  }

  // MARK: Tests

  @MainActor
  func testPhraseTapSpeaksShowsCardStopsReplaysAndRecordsOneHistoryEntry() {
    let app = launchWithPhrase(store: "e2e03-speak")

    // Tap phrase -> speaking state with the text on the card.
    speakPhrase(in: app)
    V3UITestSupport.assertPrimaryControlsAccessible(in: app)

    // Stop -> paused immediately, text stays readable.
    LocalDataUITest.tap(OutputCardUIIdentifier.stop, in: app)
    V3UITestSupport.assertPaused(in: app)
    V3UITestSupport.assertSpokenText(phraseText, in: app)

    // Replay -> speaking again.
    LocalDataUITest.tap(OutputCardUIIdentifier.replay, in: app)
    V3UITestSupport.assertSpeaking(in: app)

    // Stop again so the run ends in a deterministic state.
    LocalDataUITest.tap(OutputCardUIIdentifier.stop, in: app)
    V3UITestSupport.assertPaused(in: app)

    // Exactly one history entry: the speak, not the replay, is recorded.
    LocalDataUITest.open(.history, in: app)
    let firstEntry = V3UITestSupport.historyRow(V3UITestSupport.historyEntryID(1))
    LocalDataUITest.element(firstEntry, in: app)
    V3UITestSupport.assertText(phraseText, inside: firstEntry, in: app)
    LocalDataUITest.assertAbsent(
      V3UITestSupport.historyRow(V3UITestSupport.historyEntryID(2)), in: app)
  }

  /// Offline/airplane-mode variant of E2E-03: the same speak flow works with
  /// no network-dependent UI. The app has no network stack and the V3 runner
  /// audits the app log for network subsystem activity; real airplane mode on
  /// device is human gate H4.
  @MainActor
  func testOfflineVariantSpeaksWithoutNetworkDependentUI() {
    let app = launchWithPhrase(store: "e2e03-offline")

    for marker in ["network", "connectivity"] {
      let matches = app.descendants(matching: .any)
        .matching(NSPredicate(format: "identifier CONTAINS[c] %@", marker))
      XCTAssertEqual(
        matches.count,
        0,
        "No '\(marker)' UI should appear: phrase speak is fully offline"
      )
    }

    speakPhrase(in: app)
    LocalDataUITest.tap(OutputCardUIIdentifier.stop, in: app)
    V3UITestSupport.assertPaused(in: app)
  }
}
