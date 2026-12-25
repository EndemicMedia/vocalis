import XCTest

/// The screenshot harness: each test walks the app through the states of
/// `docs/vocalis-ipad/20` section 6 and saves one screenshot per state, in
/// every look of ``ScreenLook/all``. Run it with `scripts/ci/capture-screens.sh`.
///
/// The app runs on the test composition: fakes, fixed data, no network.
final class ScreenshotJourneyTests: ScreenshotHarnessTestCase {
  private static let water = "Do you want some water?"
  private static let waterScript = "en-everyday-water"
  private static let candidateSpeak = "expansion-candidate-[0-9A-F-]{36}-speak"

  /// What the Talk journeys that listen are launched with.
  private func listening(reading: String? = nil, answer: String? = nil) -> [String: String] {
    var environment = [
      "VOCALIS_UITEST_HEARD": Self.water,
      "VOCALIS_UITEST_EXPANSION_SCRIPT": Self.waterScript,
    ]
    environment["VOCALIS_UITEST_READING"] = reading
    environment["VOCALIS_UITEST_ANSWER"] = answer
    return environment
  }

  // MARK: First run

  @MainActor
  func testFirstRun() {
    forEachLook(environment: ["VOCALIS_UITEST_FIRST_RUN": "1"]) { shots in
      shots.capture("first-run-1-welcome", whenShowing: "firstrun-step-1")
      shots.tap("firstrun-continue")
      shots.capture("first-run-2-notice", whenShowing: "firstrun-step-2")
      shots.tap("firstrun-continue")
      shots.capture("first-run-3-language", whenShowing: "firstrun-step-3")
      shots.tap("firstrun-continue")
      shots.capture("first-run-4-answer", whenShowing: "firstrun-step-4")
      shots.tap("firstrun-answer-vocalis-speaks")
      shots.capture("first-run-5-level", whenShowing: "firstrun-step-5")
      shots.tap("firstrun-level-standard")
      shots.tap("firstrun-continue")
      shots.capture("first-run-6-device", whenShowing: "firstrun-step-6")
      shots.tap("firstrun-continue")
      shots.capture("first-run-done-talk", whenShowing: "talk-idle")
    }
  }

  // MARK: Talk

  @MainActor
  func testTalkIdleAndTyping() {
    forEachLook(environment: ["VOCALIS_UITEST_EXPANSION_SCRIPT": Self.waterScript]) { shots in
      shots.capture("talk-idle", whenShowing: "talk-idle")
      shots.tap("talk-type")
      shots.type("I need some water", into: "expansion-input")
      shots.capture("talk-typing", whenShowing: "expansion-input")
      shots.tap("expansion-submit")
      shots.capture("talk-typed-options", whenShowing: "talk-choosing")
      shots.tap(matching: Self.candidateSpeak)
      shots.capture("talk-typed-speaking", whenShowing: "talk-speaking")
      shots.tap("output-stop")
      shots.capture("talk-typed-after", whenShowing: "talk-said")
    }
  }

  @MainActor
  func testTalkListeningAndPaused() {
    forEachLook { shots in
      shots.tap("talk-start")
      shots.capture("talk-listening", whenShowing: "talk-listen")
      shots.tap("talk-pause")
      shots.capture("talk-paused", whenShowing: "talk-paused")
    }
  }

  /// Ending a conversation with nothing in it ends at once, so this one has words.
  @MainActor
  func testTalkEndAsksOnceThenEnds() {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.tap("talk-end")
      shots.capture("talk-end-ask", whenShowing: "talk-end-ask")
      shots.tap("talk-end-confirm")
      shots.capture("talk-ended", whenShowing: "talk-ended")
    }
  }

  @MainActor
  func testTalkTheyAskAndYouAnswer() {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.capture("talk-they-ask", whenShowing: "talk-your-turn")
      shots.tap("talk-talk")
      shots.capture("talk-you-answer", whenShowing: "talk-capturing")
      shots.tap("talk-capture-done")
      shots.capture("talk-options", whenShowing: "talk-choosing")
      shots.tap("talk-more-ways")
      shots.capture("talk-options-more-ways", whenShowing: "talk-choosing")
      shots.tap(matching: Self.candidateSpeak)
      shots.capture("talk-speaking", whenShowing: "talk-speaking")
      shots.tap("output-stop")
      shots.capture("talk-after", whenShowing: "talk-said")
      shots.tap("talk-talk")
      shots.tap("talk-capture-done")
      shots.capture("talk-nothing-heard", whenShowing: "talk-nothing-heard")
    }
  }

  @MainActor
  func testTalkTenseAndWhy() {
    forEachLook(environment: listening(reading: "tense")) { shots in
      shots.tap("talk-start")
      shots.capture("talk-tense", whenShowing: "talk-help")
      shots.tap("talk-status-why")
      shots.capture("talk-tense-why", whenShowing: "talk-why")
      shots.tap("talk-less")
      shots.capture("talk-show-less", whenShowing: "talk-dock")
    }
  }

  @MainActor
  func testTalkOptionsPanelAndPhrases() {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.tap("talk-options")
      shots.capture("talk-how-you-answer", whenShowing: "talk-answer-way-vocalis-speaks")
      shots.tap("talk-options")
      shots.tap("talk-ready")
      shots.capture("talk-phrases-panel", whenShowing: "panel-phrases")
    }
  }

  @MainActor
  func testTalkNoModel() {
    forEachLook(environment: ["VOCALIS_UITEST_EXPANSION_SCRIPT": "unavailable"]) { shots in
      shots.tap("talk-type")
      shots.type("I need some water", into: "expansion-input")
      shots.tap("expansion-submit")
      shots.capture("talk-no-model", whenShowing: "talk-no-model")
    }
  }

  // MARK: Partner data, notes on wordings and tips

  @MainActor
  func testTalkNoticeAndClear() {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.reveal("talk-spoken-notice")
      shots.capture("talk-notice-and-clear", whenShowing: "talk-clear")
      shots.tap("talk-spoken-notice")
      shots.capture("talk-notice-spoken", whenShowing: "talk-speaking")
      shots.tap("output-stop")
      shots.tap("talk-clear")
      shots.capture("talk-cleared")
    }
  }

  /// A pasted message switches on the reader that judges how a wording may land.
  @MainActor
  func testTalkHowItMayLand() {
    let environment = [
      "VOCALIS_UITEST_CHAT_MESSAGE": "Are you coming?",
      "VOCALIS_UITEST_EXPANSION_SCRIPT": Self.waterScript,
    ]
    forEachLook(environment: environment) { shots in
      shots.tap("talk-type")
      shots.type("water later", into: "expansion-input")
      shots.tap("expansion-submit")
      shots.capture("talk-how-it-may-land", whenShowing: "talk-choosing")
    }
  }

  @MainActor
  func testTalkTipAndReason() {
    let environment = ["VOCALIS_UITEST_HEARD": "Are you there?|\(Self.water)"]
    forEachLook(environment: environment) { shots in
      shots.tap("talk-start")
      shots.reveal("talk-help-why")
      shots.capture("talk-tip", whenShowing: "talk-help")
      shots.tap("talk-help-why")
      shots.reveal("talk-help-not-helpful")
      shots.capture("talk-tip-reason", whenShowing: "talk-why")
    }
  }

  // MARK: Set-up extras and store failure

  @MainActor
  func testExampleConversation() {
    forEachLook(environment: ["VOCALIS_UITEST_FIRST_RUN": "1"]) { shots in
      for id in [
        "firstrun-continue", "firstrun-continue", "firstrun-continue",
        "firstrun-answer-vocalis-speaks", "firstrun-level-standard", "firstrun-continue",
      ] {
        shots.tap(id)
      }
      shots.tap("firstrun-see-example")
      shots.capture("example-1", whenShowing: "firstrun-example")
      for step in 2...4 {
        shots.tap("firstrun-example-next")
        shots.capture("example-\(step)", whenShowing: "firstrun-example-line")
      }
    }
  }

  @MainActor
  func testStoreFailure() {
    forEachLook(environment: ["VOCALIS_UITEST_STORE_FAILURE": "1"]) { shots in
      shots.capture("store-failure", whenShowing: "store-failure-message")
      shots.reveal("store-failure-reset")
      shots.capture("store-failure-end", whenShowing: "store-failure-reset")
      shots.tap("store-failure-urgent")
      shots.capture("store-failure-urgent", whenShowing: "urgent-board")
    }
  }

  // MARK: Views

  @MainActor
  func testTalkViewFull() {
    talkViewJourney("full")
  }

  @MainActor
  func testTalkViewFocus() {
    talkViewJourney("focus")
  }

  @MainActor
  func testTalkViewFaceToFace() {
    talkViewJourney("facetoface")
  }

  /// The key states of one view: the panel, the question, the wordings, speaking.
  @MainActor
  private func talkViewJourney(_ view: String) {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.tap("talk-view")
      shots.capture("view-\(view)-panel", whenShowing: "panel-view")
      shots.tap("talk-view-\(view)")
      shots.tap("panel-close")
      shots.scrollToTop()
      shots.capture("view-\(view)-they-ask", whenShowing: "talk-your-turn")
      shots.tap("talk-talk")
      shots.tap("talk-capture-done")
      shots.capture("view-\(view)-options", whenShowing: "talk-choosing")
      shots.tap(matching: Self.candidateSpeak)
      shots.scrollToTop()
      shots.capture("view-\(view)-speaking", whenShowing: "talk-speaking")
    }
  }

  // MARK: Show large

  @MainActor
  func testShowLarge() {
    forEachLook(
      environment: listening(reading: "asked", answer: "myself")
    ) { shots in
      shots.tap("talk-start")
      shots.tap("talk-answer-yes")
      shots.capture("show-large", whenShowing: "large-text")
      shots.tap("large-said-it")
      shots.capture("show-large-after", whenShowing: "talk-said")
    }
  }

  // MARK: Phrases, History, Settings, Urgent

  @MainActor
  func testPhrases() {
    forEachLook { shots in
      shots.tap("tab-phrases")
      shots.capture("phrases", whenShowing: "screen-phrases")
      shots.tap("phrases-add")
      shots.capture("phrases-add", whenShowing: "phrases-form")
      shots.tap("phrases-form-cancel")
    }
  }

  @MainActor
  func testHistoryConversationAndExport() {
    forEachLook(environment: listening(reading: "asked")) { shots in
      shots.tap("talk-start")
      shots.tap("talk-talk")
      shots.tap("talk-capture-done")
      shots.tap(matching: Self.candidateSpeak)
      shots.tap("output-stop")
      shots.tap("talk-end")
      shots.tap("talk-end-confirm")
      shots.tap("tab-history")
      shots.capture("history-list", whenShowing: "history-list")
      shots.tap(matching: "history-conversation-[0-9A-F-]{36}")
      shots.capture("history-conversation", whenShowing: "history-detail")
      shots.tap("history-export")
      shots.capture("history-export", whenShowing: "export-preview")
    }
  }

  @MainActor
  func testSettings() {
    forEachLook { shots in
      shots.tap("tab-settings")
      shots.capture("settings", whenShowing: "screen-settings")
      shots.app.swipeUp()
      shots.capture("settings-more")
    }
  }

  /// Each section on its own screen, or beside the list where there is room.
  @MainActor
  func testSettingsSections() {
    forEachLook { shots in
      shots.tap("tab-settings")
      for (section, shows) in [
        ("showing", "settings-level-standard"), ("model", "settings-model-status"),
        ("accessibility", "settings-run-setup"), ("history", "settings-privacy"),
      ] {
        shots.tap("settings-section-\(section)")
        shots.capture("settings-\(section)", whenShowing: shows)
        shots.app.swipeUp()
        shots.capture("settings-\(section)-more")
        shots.app.swipeDown()
        shots.tapIfPresent("settings-back")
      }
    }
  }

  @MainActor
  func testUrgent() {
    forEachLook { shots in
      shots.tap("urgent-button")
      shots.capture("urgent-board", whenShowing: "urgent-board")
      shots.tap(matching: "urgent-phrase-[0-9A-F-]{36}")
      shots.capture("urgent-speaking", whenShowing: "urgent-stop")
    }
  }
}
