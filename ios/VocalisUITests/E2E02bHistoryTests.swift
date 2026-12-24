import XCTest

/// E2E-02b: history store/read/search/delete/clear and the history-off mode
/// that stores no text, against the app's deterministic test-mode fakes
/// (V2-T11).
final class E2E02bHistoryTests: XCTestCase {
  private let newestEntryID = "46000000-0000-0000-0000-000000000101"
  private let olderEntryID = "46000000-0000-0000-0000-000000000102"
  private let newestText = "E2E history agua, por favor."
  private let olderText = "E2E history repeat please."

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private var newestRow: String {
    "history-row-\(newestEntryID)"
  }

  private var olderRow: String {
    "history-row-\(olderEntryID)"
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
  private func historyDisabledSeed() -> String {
    LocalDataUITest.json(
      LocalDataUISettingsSeed(
        isHistoryEnabled: false,
        profile: LocalDataUIProfileSeed(primaryLanguage: "en")
      ))
  }

  @MainActor
  func testHistoryStoreSearchReadDeleteAndClear() throws {
    let store = "e2e02b-history"
    let app = LocalDataUITest.launch(
      store: store, resetting: true, historySeed: historySeed())
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.openSinglePhrases(in: app)

    // Both entries are stored and listed newest first.
    let newest = LocalDataUITest.element(newestRow, in: app)
    let older = LocalDataUITest.element(olderRow, in: app)
    XCTAssertLessThan(newest.frame.midY, older.frame.midY, "History must list newest first")

    // Accessibility smoke: search field and row delete action.
    LocalDataUITest.assertNonEmptyLabel("history-search", in: app)
    LocalDataUITest.assertTouchTarget("\(olderRow)-delete", in: app)

    // Search is case- and diacritic-insensitive; a miss shows no results.
    LocalDataUITest.type("agua", into: "history-search", in: app)
    LocalDataUITest.element(newestRow, in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.type("zzz", into: "history-search", in: app)
    LocalDataUITest.element("history-no-results", in: app)
    LocalDataUITest.tap("history-search-clear", in: app)
    LocalDataUITest.element(olderRow, in: app)

    // Single-entry delete leaves at once and can be undone.
    LocalDataUITest.tap("\(olderRow)-delete", in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.tap("history-undo-action", in: app)
    LocalDataUITest.element(olderRow, in: app)
    LocalDataUITest.tap("\(olderRow)-delete", in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.element(newestRow, in: app)

    // Leaving the place writes the deletion. Relaunch: the remaining entry and
    // the deletion both persisted.
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.relaunch(app, store: store)
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.openSinglePhrases(in: app)
    LocalDataUITest.element(newestRow, in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)

    // Clear all asks for confirmation and leaves the empty state.
    LocalDataUITest.assertHittable("history-clear", in: app)
    LocalDataUITest.tap("history-clear", in: app)
    LocalDataUITest.tapAction("history-clear-confirm", label: "Clear history", in: app)
    LocalDataUITest.element("history-empty", in: app)

    LocalDataUITest.relaunch(app, store: store)
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element("history-empty", in: app)
    LocalDataUITest.assertAbsent(newestRow, in: app)
  }

  @MainActor
  func testHistoryOffModePersistsNoText() throws {
    let store = "e2e02b-history-off"
    let app = LocalDataUITest.launch(
      store: store,
      resetting: true,
      historySeed: historySeed(),
      settingsSeed: historyDisabledSeed()
    )
    LocalDataUITest.open(.history, in: app)

    LocalDataUITest.openSinglePhrases(in: app)
    // Off with entries recorded earlier: banner plus deletable entries.
    LocalDataUITest.element("history-disabled-banner", in: app)
    LocalDataUITest.element(newestRow, in: app)
    LocalDataUITest.element(olderRow, in: app)
    LocalDataUITest.assertTouchTarget("\(newestRow)-delete", in: app)

    // Deleting every stored entry leaves the disabled state.
    LocalDataUITest.tap("\(newestRow)-delete", in: app)
    LocalDataUITest.assertAbsent(newestRow, in: app)
    LocalDataUITest.tap("\(olderRow)-delete", in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.element("history-disabled", in: app)

    // Searching for the deleted text finds nothing: it is not stored.
    LocalDataUITest.type("agua", into: "history-search", in: app)
    LocalDataUITest.element("history-disabled", in: app)
    LocalDataUITest.assertAbsent(newestRow, in: app)
    LocalDataUITest.tap("history-search-clear", in: app)

    // Leaving the place writes the last deletion.
    LocalDataUITest.open(.phrases, in: app)
    LocalDataUITest.open(.history, in: app)

    // Relaunch: the off setting persisted and no entry text came back.
    LocalDataUITest.relaunch(app, store: store)
    LocalDataUITest.open(.history, in: app)
    LocalDataUITest.element("history-disabled", in: app)
    LocalDataUITest.assertAbsent(newestRow, in: app)
    LocalDataUITest.assertAbsent(olderRow, in: app)
    LocalDataUITest.assertNoText(newestText, in: app)
    LocalDataUITest.assertNoText(olderText, in: app)
  }
}
