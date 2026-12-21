import XCTest

/// E2E-03b: save a history utterance as a phrase, delete a single history
/// entry, clear the history and verify the result survives a relaunch
/// (V3-T12; depends on the V3-T09 history actions).
///
/// The history store is seeded through the V2 launch environment
/// (``LocalDataUITest``) and persists in the named UI-test store, so the
/// relaunch sees only what the previous launch wrote.
final class E2E03bHistoryPhraseTests: XCTestCase {
  private let newestEntryID = "46000000-0000-0000-0000-000000000101"
  private let olderEntryID = "46000000-0000-0000-0000-000000000102"
  private let newestText = "E2E history saved phrase."
  private let olderText = "E2E history deleted phrase."

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  /// Two seeded entries, newest first, written with the contract's JSON shape.
  @MainActor
  private func historySeed() -> String {
    let reference = Date(timeIntervalSince1970: 1_798_761_600)
    return LocalDataUITest.json([
      LocalDataUIHistorySeed(
        id: newestEntryID,
        text: newestText,
        language: "pt-BR",
        source: "speech",
        createdAt: reference.addingTimeInterval(10).timeIntervalSinceReferenceDate
      ),
      LocalDataUIHistorySeed(
        id: olderEntryID,
        text: olderText,
        language: "en",
        source: "text",
        createdAt: reference.addingTimeInterval(5).timeIntervalSinceReferenceDate
      ),
    ])
  }

  @MainActor
  func testSaveHistoryAsPhraseDeleteClearAndRelaunchPersistence() {
    let store = "e2e03b-history-phrase"
    let app = V3UITestSupport.launch(
      store: store, resetting: true, historySeed: historySeed())

    let newestRow = V3UITestSupport.historyRow(newestEntryID)
    let olderRow = V3UITestSupport.historyRow(olderEntryID)
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element(newestRow, in: app)
    LocalDataUITest.element(olderRow, in: app)

    // Save the newest utterance as a phrase (V3-T09 action).
    LocalDataUITest.tap(
      V3UITestSupport.historyRowAction(HistoryRowActionUI.savePhrase, entryID: newestEntryID),
      in: app)

    // The saved utterance appears verbatim in the phrase bank.
    LocalDataUITest.open(.phrases, in: app)
    let savedPhrase = V3UITestSupport.phraseRow(LocalDataUITest.firstPhraseID)
    LocalDataUITest.element(savedPhrase, in: app)
    V3UITestSupport.assertText(newestText, inside: savedPhrase, in: app)

    // Delete one entry, then clear the rest.
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.tap(
      V3UITestSupport.historyRowAction(HistoryRowActionUI.delete, entryID: olderEntryID), in: app)
    LocalDataUITest.tapAction("history-delete-confirm", label: "Delete entry", in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.element(newestRow, in: app)

    LocalDataUITest.tap("history-clear", in: app)
    LocalDataUITest.tapAction("history-clear-confirm", label: "Clear history", in: app)
    LocalDataUITest.element("history-empty", in: app)

    // Relaunch: the saved phrase persisted, history stayed empty.
    V3UITestSupport.relaunch(app, store: store)
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.element(savedPhrase, in: app)
    V3UITestSupport.assertText(newestText, inside: savedPhrase, in: app)

    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element("history-empty", in: app)
    LocalDataUITest.assertAbsent(newestRow, in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.assertNoText(newestText, in: app)
    LocalDataUITest.assertNoText(olderText, in: app)
  }
}
