import XCTest

/// Usability fixes of step U0 (`docs/vocalis-ipad/19-ui-redesign-notes.md`):
/// state survives a change of place, typed text can be spoken at once, Stop is
/// reachable, and a sentence can be copied.
final class E2EU0UsabilityTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  /// U0-2, U0-3 and Copy: type, one tap, spoken, no error, Stop hittable.
  @MainActor
  func testSpeakWhatITypedAtOnceThenStopAndCopy() {
    let app = V4UITestSupport.launch(
      store: "e2eu0-typed",
      script: [],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.speakTypedText(in: app)

    V4UITestSupport.assertSpeaking(in: app)
    V4UITestSupport.assertNoError(in: app)
    V4UITestSupport.stopSpeaking(in: app)

    let id = V4UITestSupport.onlyCandidateID(in: app)
    let copy = ExpansionUIIdentifier.candidate(id) + "-copy"
    LocalDataUITest.tap(copy, in: app)
    V4UITestSupport.assertLabel("Copied", on: copy, in: app)
  }

  /// U0-1: type, open Phrases, return; text and suggestions are still there.
  @MainActor
  func testTextAndSuggestionsSurviveAChangeOfPlace() {
    let app = V4UITestSupport.launch(
      store: "e2eu0-places",
      script: [V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)

    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.element("phrases-empty", in: app)
    LocalDataUITest.open(.communicate, in: app)

    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
    let input = LocalDataUITest.element(ExpansionUIIdentifier.input, in: app)
    XCTAssertEqual(input.value as? String, V4UITestExpansion.happyInput)
  }
}
