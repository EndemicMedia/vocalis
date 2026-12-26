import XCTest

/// E2E-02: phrase bank add/edit/favorite/delete/undo/search and relaunch
/// persistence, against the app's deterministic test-mode fakes (V2-T11).
final class E2E02PhraseBankTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testAddEditFavoriteDeleteUndoAndSearch() throws {
    let app = LocalDataUITest.launch(store: "e2e02-crud", resetting: true)
    LocalDataUITest.open(.phrases, in: app)

    // Fresh store: empty state, and the add actions are real targets.
    LocalDataUITest.element("phrases-empty", in: app)
    LocalDataUITest.assertHittable("phrases-add", in: app)
    LocalDataUITest.assertTouchTarget("phrases-empty-add", in: app)

    // Add.
    LocalDataUITest.tap("phrases-add", in: app)
    LocalDataUITest.element("phrases-form", in: app)
    LocalDataUITest.type("E2E phrase alpha", into: "phrases-form-text", in: app)
    LocalDataUITest.assertTouchTarget(
      "phrases-form-save", in: app, minimum: LocalDataUITest.primaryTouchTarget)
    LocalDataUITest.tap("phrases-form-save", in: app)
    let row = LocalDataUITest.firstPhraseRow
    LocalDataUITest.element(row, in: app)
    LocalDataUITest.assertText("E2E phrase alpha", in: app)

    // Favorite, change and delete are in Edit mode. A favorite is listed in its
    // group and the action label changes.
    LocalDataUITest.tap("phrases-edit-mode", in: app)
    let favorite = "\(row)-favorite"
    LocalDataUITest.assertTouchTarget(favorite, in: app)
    let favoriteLabelBefore = LocalDataUITest.element(favorite, in: app).label
    LocalDataUITest.tap(favorite, in: app)
    LocalDataUITest.tap("phrases-group-favorites", in: app)
    LocalDataUITest.element(row, in: app)
    let favoriteLabelAfter = LocalDataUITest.element(favorite, in: app).label
    XCTAssertFalse(favoriteLabelBefore.isEmpty)
    XCTAssertNotEqual(
      favoriteLabelBefore, favoriteLabelAfter, "Favorite action label must reflect the new state")

    // Edit keeps the row identity and stores the new text verbatim.
    LocalDataUITest.assertTouchTarget("\(row)-edit", in: app)
    LocalDataUITest.tap("\(row)-edit", in: app)
    LocalDataUITest.element("phrases-form", in: app)
    LocalDataUITest.replaceText(
      in: "phrases-form-text", with: "E2E phrase alpha edited", in: app)
    LocalDataUITest.tap("phrases-form-save", in: app)
    LocalDataUITest.element(row, in: app)
    LocalDataUITest.assertText("E2E phrase alpha edited", in: app)
    LocalDataUITest.assertNoText("E2E phrase alpha", in: app)

    // Search filters, a miss shows the no-results state, clear restores.
    LocalDataUITest.type("alpha", into: "phrases-search", in: app)
    LocalDataUITest.element(row, in: app)
    LocalDataUITest.type("zzz", into: "phrases-search", in: app)
    LocalDataUITest.element("phrases-no-results", in: app)
    LocalDataUITest.tap("phrases-search-clear", in: app)
    LocalDataUITest.element(row, in: app)

    // Delete acts at once, then undo restores the same row.
    LocalDataUITest.assertTouchTarget("\(row)-delete", in: app)
    LocalDataUITest.tap("\(row)-delete", in: app)
    LocalDataUITest.element("phrases-undo-bar", in: app)
    LocalDataUITest.assertAbsent(row, in: app)
    LocalDataUITest.tap("phrases-undo-action", in: app)
    LocalDataUITest.element(row, in: app)
    LocalDataUITest.assertAbsent("phrases-undo-bar", in: app)

    // Dismissing undo makes the deletion final: the bank is empty again.
    LocalDataUITest.tap("\(row)-delete", in: app)
    LocalDataUITest.element("phrases-undo-bar", in: app)
    LocalDataUITest.tap("phrases-undo-dismiss", in: app)
    LocalDataUITest.assertAbsent(row, in: app)
    LocalDataUITest.element("phrases-empty", in: app)
  }

  @MainActor
  func testDataSurvivesRelaunch() throws {
    let store = "e2e02-relaunch"
    let app = LocalDataUITest.launch(store: store, resetting: true)
    LocalDataUITest.open(.phrases, in: app)

    // Add, edit and favorite in the first launch.
    LocalDataUITest.tap("phrases-add", in: app)
    LocalDataUITest.element("phrases-form", in: app)
    LocalDataUITest.type("E2E phrase persist", into: "phrases-form-text", in: app)
    LocalDataUITest.tap("phrases-form-save", in: app)
    let row = LocalDataUITest.firstPhraseRow
    LocalDataUITest.element(row, in: app)

    LocalDataUITest.tap("phrases-edit-mode", in: app)
    LocalDataUITest.tap("\(row)-edit", in: app)
    LocalDataUITest.element("phrases-form", in: app)
    LocalDataUITest.replaceText(
      in: "phrases-form-text", with: "E2E phrase persisted", in: app)
    LocalDataUITest.tap("phrases-form-save", in: app)
    LocalDataUITest.tap("\(row)-favorite", in: app)
    LocalDataUITest.tap("phrases-group-favorites", in: app)
    LocalDataUITest.element(row, in: app)

    // Relaunch: the store, not the launch seeds, must supply the data.
    LocalDataUITest.relaunch(app, store: store)
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.element(row, in: app)
    LocalDataUITest.assertText("E2E phrase persisted", in: app)
    LocalDataUITest.assertNoText("E2E phrase persist", in: app)
    LocalDataUITest.tap("phrases-group-favorites", in: app)
    LocalDataUITest.element(row, in: app)

    // A final deletion also survives the next relaunch.
    LocalDataUITest.tap("phrases-edit-mode", in: app)
    LocalDataUITest.tap("\(row)-delete", in: app)
    LocalDataUITest.element("phrases-undo-bar", in: app)
    LocalDataUITest.tap("phrases-undo-dismiss", in: app)
    LocalDataUITest.assertAbsent(row, in: app)

    LocalDataUITest.relaunch(app, store: store)
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.assertAbsent(row, in: app)
    LocalDataUITest.element("phrases-empty", in: app)
  }

  @MainActor
  func testCommandFFocusesSearch() {
    let app = LocalDataUITest.launch(store: "e2e02-command-f", resetting: true)
    LocalDataUITest.open(.phrases, in: app)
    let search = LocalDataUITest.element("phrases-search", in: app)

    app.typeKey("f", modifierFlags: .command)
    app.typeText("water")

    XCTAssertEqual(search.value as? String, "water")
    LocalDataUITest.element("phrases-no-results", in: app)
  }

  @MainActor
  func testASearchWithoutResultsOffersToAddThoseWords() {
    let app = LocalDataUITest.launch(store: "e2e02-no-results", resetting: true)
    LocalDataUITest.open(.phrases, in: app)
    V3UITestSupport.addPhrase("E2E phrase alpha", in: app)

    LocalDataUITest.type("E2E phrase beta", into: "phrases-search", in: app)
    LocalDataUITest.tap("phrases-no-results-add", in: app)

    let field = LocalDataUITest.element("phrases-form-text", in: app)
    XCTAssertEqual(field.value as? String, "E2E phrase beta")
  }

  @MainActor
  func testEditModeDoesNotSpeakAndHearItRecordsNothing() {
    let app = V3UITestSupport.launch(
      store: "e2e02-edit-mode", resetting: true, speechMilliseconds: 30_000)
    LocalDataUITest.open(.phrases, in: app)
    V3UITestSupport.addPhrase("E2E phrase alpha", in: app)

    LocalDataUITest.tap("phrases-edit-mode", in: app)
    LocalDataUITest.element("phrases-edit-note", in: app)
    LocalDataUITest.assertAbsent(
      V3UITestSupport.phraseSpeak(LocalDataUITest.firstPhraseID), in: app)

    LocalDataUITest.tap("\(LocalDataUITest.firstPhraseRow)-edit", in: app)
    LocalDataUITest.tap("phrases-form-hear", in: app)
    V3UITestSupport.assertSpeaking(in: app)
    V3UITestSupport.assertSpokenText("E2E phrase alpha", in: app)
    LocalDataUITest.tap(OutputCardUIIdentifier.stop, in: app)

    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element("history-empty", in: app)
  }
}
