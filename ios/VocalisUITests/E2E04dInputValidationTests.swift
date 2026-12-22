import XCTest

/// E2E-04d: empty input is a no-op and malformed model output is rejected with
/// an error state (V4-T12, FR-039, FR-045, FR-097).
///
/// Scripted responses are consumed FIFO. A later successful expansion proves
/// that an ignored submit did not consume a response, and a retry after a
/// failure proves the error state did not swallow the next response.
final class E2E04dInputValidationTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testEmptyAndWhitespaceInputAreNoOps() {
    let app = V4UITestSupport.launch(
      store: "e2e04d-empty-input",
      script: [V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.assertEmptyPrompt(in: app)
    V4UITestSupport.assertSubmitDisabled(in: app)

    V4UITestSupport.typeFragment("   ", in: app)
    V4UITestSupport.assertSubmitDisabled(in: app)
    V4UITestSupport.assertEmptyPrompt(in: app)

    // Appends to the blanks: submit trims them.
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
  }

  @MainActor
  func testMalformedOutputIsRejectedAndRetryRecovers() {
    let app = V4UITestSupport.launch(
      store: "e2e04d-malformed",
      script: [V4UITestExpansion.malformed, V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)

    V4UITestSupport.assertError(containing: ExpansionUIText.errorMalformed, in: app)
    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.assertRetryVisible(in: app)

    V4UITestSupport.retry(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
    V4UITestSupport.assertNoError(in: app)
  }

  @MainActor
  func testPartialMalformedKeepsValidCandidatesAndFlagsThem() {
    let app = V4UITestSupport.launch(
      store: "e2e04d-partial",
      script: [V4UITestExpansion.partialFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.partialInput, in: app)
    V4UITestSupport.submit(in: app)

    V4UITestSupport.assertPartialNotice(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.partialCandidateIDs,
      texts: V4UITestExpansion.partialCandidateTexts,
      in: app)
    V4UITestSupport.assertSingleCandidateNotice(in: app)
    V4UITestSupport.assertNoError(in: app)
  }

  @MainActor
  func testEmptyModelResultShowsEmptyStateAndRetryRecovers() {
    let app = V4UITestSupport.launch(
      store: "e2e04d-empty-result",
      script: [V4UITestExpansion.empty, V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)

    V4UITestSupport.assertEmptyResult(in: app)
    V4UITestSupport.assertNoCandidates(in: app)
    V4UITestSupport.assertRetryVisible(in: app)

    V4UITestSupport.retry(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
  }
}
