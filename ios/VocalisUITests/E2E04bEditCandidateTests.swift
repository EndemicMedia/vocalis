import XCTest

/// E2E-04b: edit a candidate, speak the edited text and see the user-authored
/// marking (V4-T12, FR-035, FR-099).
///
/// The edited candidate keeps its identity, so every assertion uses the same
/// pinned candidate identifier before and after the edit.
final class E2E04bEditCandidateTests: XCTestCase {
  private let candidateID = V4UITestExpansion.happyCandidateIDs[0]
  private let originalText = V4UITestExpansion.happyCandidateTexts[0]
  private let editedText = "I need some water, please, now."

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testEditCandidateSpeaksEditedTextAndMarksUserAuthored() {
    let app = V4UITestSupport.launch(
      store: "e2e04b-edit",
      script: [V4UITestExpansion.happyFragmentID],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)
    V4UITestSupport.assertAuthorship(
      ExpansionUIText.authorshipGenerated, candidateID: candidateID, in: app)

    V4UITestSupport.beginEditing(candidateID, in: app)
    V4UITestSupport.replaceEditorText(with: editedText, in: app)
    V4UITestSupport.saveEditor(in: app)

    // The card shows the edited text and the user-authored badge.
    V4UITestSupport.assertLabel(
      editedText, on: ExpansionUIIdentifier.candidateText(candidateID), in: app)
    V4UITestSupport.assertAuthorship(
      ExpansionUIText.authorshipEdited, candidateID: candidateID, in: app)

    V4UITestSupport.speak(candidateID, in: app)
    V4UITestSupport.assertSpeaking(in: app)
    V4UITestSupport.stopSpeaking(in: app)

    // History records the edited text, never the original suggestion.
    V4UITestSupport.openHistory(in: app)
    V4UITestSupport.assertHistoryEntry(
      containing: editedText,
      metadataContains: ExpansionUIText.historySourceTyped,
      in: app)
    V4UITestSupport.assertHistoryDoesNotContain(originalText, in: app)
  }

  @MainActor
  func testEmptyEditIsRejectedWithoutChangingTheCandidate() {
    let app = V4UITestSupport.launch(
      store: "e2e04b-invalid",
      script: [V4UITestExpansion.happyFragmentID])

    V4UITestSupport.assertMounted(in: app)
    V4UITestSupport.typeFragment(V4UITestExpansion.happyInput, in: app)
    V4UITestSupport.submit(in: app)
    V4UITestSupport.assertCandidates(
      ids: V4UITestExpansion.happyCandidateIDs,
      texts: V4UITestExpansion.happyCandidateTexts,
      in: app)

    V4UITestSupport.beginEditing(candidateID, in: app)
    V4UITestSupport.replaceEditorText(with: "", in: app)
    LocalDataUITest.tap(ExpansionUIIdentifier.editorSave, in: app)
    V4UITestSupport.assertEditorError(in: app)

    // The draft was rejected: the card still shows the original text.
    V4UITestSupport.assertLabel(
      originalText, on: ExpansionUIIdentifier.candidateText(candidateID), in: app)

    LocalDataUITest.tap(ExpansionUIIdentifier.editorCancel, in: app)
    LocalDataUITest.assertAbsent(ExpansionUIIdentifier.editor, in: app)
  }
}
