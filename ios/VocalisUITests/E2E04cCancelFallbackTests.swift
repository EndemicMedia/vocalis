import XCTest

/// E2E-04c: retry after a timeout, cancel an in-flight request without a stale
/// result, and use the manual fallback when the model is unavailable (V4-T12,
/// FR-012, FR-039, FR-097, NFR-013).
///
/// The expansion fake is scripted per launch with
/// `VOCALIS_UITEST_EXPANSION_SCRIPT`; each `expand` call consumes the next
/// step, so a retry after a failure proves which scripted response was used.
final class E2E04cCancelFallbackTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testTimeoutShowsErrorAndRetryRecovers() {
    let app = V4UITestSupport.launch(
      store: "e2e04c-timeout",
      script: [V4UITestExpansion.timeout, V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)

    V4UITestSupport.assertError(containing: ExpansionUIText.errorTimedOut, in: app)
    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.assertFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.assertRetryVisible(in: app)

    V4UITestSupport.retry(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
    V4UITestSupport.assertNoError(in: app)
  }

  @MainActor
  func testCancelDropsInFlightResultAndRetryUsesTheNextScriptedResponse() {
    let app = V4UITestSupport.launch(
      store: "e2e04c-cancel",
      script: [V4UITestExpansion.hang, V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertLoading(in: app)

    V4UITestSupport.cancel(in: app)
    V4UITestSupport.assertNotLoading(in: app)
    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.assertRetryVisible(in: app)
    V4UITestSupport.assertFragment(V4UITestExpansion.happyInput, in: app)

    // If the cancelled hang had leaked its completion, the state would still
    // be idle and no candidate would appear.
    V4UITestSupport.retry(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
  }

  @MainActor
  func testModelUnavailableOffersManualFallbackThatSpeaksTypedText() {
    let app = V4UITestSupport.launch(
      store: "e2e04c-fallback",
      script: [V4UITestExpansion.unavailable],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    // Speak as typed is there before anything fails.
    LocalDataUITest.element(ExpansionUIIdentifier.fallbackSpeak, in: app)
    V4UITestSupport.submit(in: app)

    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.assertFallback(in: app)

    V4UITestSupport.speakTypedText(in: app)
    V4UITestSupport.assertSpeaking(in: app)
    // Exactly the typed text is spoken, with no wording by the app.
    V4UITestSupport.assertLabel(
      V4UITestExpansion.happyInput, on: ExpansionUIIdentifier.outputText, in: app)
    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.stopSpeaking(in: app)

    // The manual path records the text that was actually spoken.
    V4UITestSupport.openHistory(in: app)
    V4UITestSupport.assertHistoryEntry(
      containing: V4UITestExpansion.happyInput,
      metadataContains: ExpansionUIText.historySourceTyped,
      in: app)

    // The phrase bank stays available as the other fallback path.
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.element("phrases-empty", in: app)
  }
}
