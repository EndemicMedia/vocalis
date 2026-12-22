import XCTest

/// E2E-04: type a fragment, see candidates, select one, observe the TTS
/// state, and find the recorded history entry (V4-T12, FR-031, FR-033,
/// FR-063).
///
/// The expansion fake is scripted per launch with
/// `VOCALIS_UITEST_EXPANSION_SCRIPT`; the V4 runner audits the run for
/// network activity and log content. Real airplane mode on a physical iPad is
/// human gate H4.
final class E2E04TextExpansionTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testFragmentToCandidatesSpeakAndHistoryEntry() {
    let store = "e2e04-happy"
    let app = V4UITestSupport.launch(
      store: store,
      script: [V4UITestExpansion.happyFragmentID],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.assertEmptyPrompt(in: app)

    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)

    // The fragment stays visible verbatim above the candidates (FR-032).
    V4UITestSupport.assertFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)

    // Select the first candidate and observe the visible TTS state.
    V4UITestSupport.speak(V4UITestExpansion.happyCandidateIDs[0], in: app)
    V4UITestSupport.assertSpeaking(in: app)
    V4UITestSupport.stopSpeaking(in: app)

    // The utterance was recorded with the candidate text and typed source.
    // The row does not surface the input fragment or model metadata; V4-T09
    // persistence tests assert those fields, and the V4-T12 handoff requests a
    // history provenance surface for a UI-level assertion.
    V4UITestSupport.openHistory(in: app)
    V4UITestSupport.assertHistoryEntry(
      containing: V4UITestExpansion.happyCandidateTexts[0],
      metadataContains: ExpansionUIText.historySourceTyped,
      in: app)
    V4UITestSupport.assertHistoryDoesNotContain(V4UITestExpansion.happyInput, in: app)

    // The history entry survives a relaunch against the same store.
    V4UITestSupport.relaunch(app, store: store)
    V4UITestSupport.openHistory(in: app)
    V4UITestSupport.assertHistoryEntry(
      containing: V4UITestExpansion.happyCandidateTexts[0],
      metadataContains: ExpansionUIText.historySourceTyped,
      in: app)
  }

  /// Offline/airplane-mode variant of E2E-04 (V4-T12 tests column).
  ///
  /// The app runs on deterministic local fakes, so no network-dependent UI may
  /// appear and no network request may happen. The V4 runner's static and
  /// runtime no-network audits fail the gate on any network API or subsystem
  /// activity; real airplane mode is H4.
  @MainActor
  func testOfflineVariantHasNoNetworkDependentUI() {
    let app = V4UITestSupport.launch(
      store: "e2e04-offline",
      script: [V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    let modelElements = app.descendants(matching: .any)
      .matching(NSPredicate(format: "identifier CONTAINS[c] %@", "model"))
    XCTAssertEqual(
      modelElements.count,
      0,
      "No model setup/download UI should appear during a local expansion")

    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
  }
}
