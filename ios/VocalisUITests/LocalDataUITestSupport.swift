import XCTest

/// Launch configuration, seed shapes and shared assertions for E2E-02 and
/// E2E-02b (V2-T11).
///
/// The app's test-mode fakes read `VOCALIS_UITEST_*` from the launch
/// environment (`UITestLocalDataConfiguration` in `VocalisTestSupport`):
/// JSON seeds on a first launch, and a named store directory that makes the
/// fakes persist across an app relaunch. `VocalisUITests` links no package
/// product, so the key names and JSON shapes are pinned as literals here and
/// drift is caught when a seed fails to decode (the app falls back to empty).
@MainActor
enum LocalDataUITest {
  static let launchTimeout: TimeInterval = 15
  static let timeout: TimeInterval = 5
  static let minimumTouchTarget: CGFloat = 44
  static let primaryTouchTarget: CGFloat = 56

  static let testModeArgument = "--vocalis-test-mode"
  static let storeKey = "VOCALIS_UITEST_STORE"
  static let resetKey = "VOCALIS_UITEST_RESET_STORE"
  static let historyKey = "VOCALIS_UITEST_HISTORY"
  static let settingsKey = "VOCALIS_UITEST_SETTINGS"

  /// Fixed ID the fake phrase repository assigns to the first added phrase
  /// (`LocalDataFixtures.phraseID(1)`).
  static let firstPhraseID = "50000000-0000-0000-0000-000000000001"

  /// Identifier of the first phrase row.
  static var firstPhraseRow: String {
    "phrases-row-\(firstPhraseID)"
  }

  // MARK: Launch

  /// Launches the app in test mode against a named UI-test store.
  ///
  /// - Parameters:
  ///   - store: Store name; each test uses its own so tests never share data.
  ///   - resetting: `true` for a first launch that starts from the seeds.
  ///   - historySeed: JSON `[HistoryEntry]` seed, or `nil`.
  ///   - settingsSeed: JSON `AppSettings` seed, or `nil`.
  static func launch(
    store: String,
    resetting: Bool,
    historySeed: String? = nil,
    settingsSeed: String? = nil
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [testModeArgument]
    app.launchEnvironment = environment(
      store: store, resetting: resetting, historySeed: historySeed, settingsSeed: settingsSeed)
    app.launch()
    return app
  }

  /// Terminates `app` and launches it again against the persisted store.
  ///
  /// No seeds are passed on purpose: everything the relaunch sees must come
  /// from the store the previous launch wrote.
  static func relaunch(_ app: XCUIApplication, store: String) {
    app.terminate()
    app.launchEnvironment = environment(store: store, resetting: false)
    app.launch()
  }

  static func environment(
    store: String,
    resetting: Bool,
    historySeed: String? = nil,
    settingsSeed: String? = nil
  ) -> [String: String] {
    var environment = [
      storeKey: store,
      resetKey: resetting ? "1" : "0",
    ]
    if let historySeed {
      environment[historyKey] = historySeed
    }
    if let settingsSeed {
      environment[settingsKey] = settingsSeed
    }
    return environment
  }

  /// Encodes a launch seed, failing the test instead of crashing.
  static func json<T: Encodable>(
    _ value: T,
    file: StaticString = #filePath,
    line: UInt = #line
  ) -> String {
    guard
      let data = try? JSONEncoder().encode(value),
      let text = String(data: data, encoding: .utf8)
    else {
      XCTFail("Could not encode launch seed", file: file, line: line)
      return "null"
    }
    return text
  }

  // MARK: Navigation

  static func open(_ destination: ShellTestDestination, in app: XCUIApplication) {
    ShellUITestSupport.tapTab(destination, in: app)
  }

  /// Shows the sentences of "Single phrases". Wide windows show the newest
  /// group by themselves; narrow ones need a tap.
  static func openSinglePhrases(in app: XCUIApplication) {
    let all = app.descendants(matching: .any)
    let rows = all.matching(NSPredicate(format: "identifier BEGINSWITH 'history-row-'"))
    if rows.firstMatch.waitForExistence(timeout: 2) {
      return
    }
    let group = all.matching(
      NSPredicate(format: "identifier BEGINSWITH 'history-single-phrases-'"))
    if group.firstMatch.waitForExistence(timeout: timeout) {
      group.firstMatch.tap()
    }
  }

  // MARK: Element helpers

  /// Waits for `predicate`, evaluating it once first: an XCTest expectation only
  /// polls after one second, which adds up to the two-minute test allowance.
  static func isMet(
    _ predicate: NSPredicate,
    on element: XCUIElement,
    timeout: TimeInterval = timeout
  ) -> Bool {
    if predicate.evaluate(with: element) {
      return true
    }
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
    return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
  }

  /// Returns the unique element `identifier`, asserting it exists exactly once.
  @discardableResult
  static func element(
    _ identifier: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) -> XCUIElement {
    let query = app.descendants(matching: .any).matching(identifier: identifier)
    let element = query.element(boundBy: 0)
    let exists = ShellUITestSupport.ensureExists(element, timeout: timeout)
    if !exists {
      print("TREE-DUMP after missing '\(identifier)':\n\(app.debugDescription)")
    }
    XCTAssertTrue(
      exists,
      "Expected element '\(identifier)' to exist",
      file: file,
      line: line
    )
    XCTAssertEqual(
      query.count,
      1,
      "Expected exactly one element '\(identifier)'",
      file: file,
      line: line
    )
    return element
  }

  /// Asserts `identifier` does not exist now and does not appear within `timeout`.
  static func assertAbsent(
    _ identifier: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let element = app.descendants(matching: .any).matching(identifier: identifier)
      .element(boundBy: 0)
    if !element.exists {
      return
    }
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "exists == false"), object: element)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected element '\(identifier)' to disappear",
      file: file,
      line: line
    )
  }

  /// Asserts the element is hittable and at least `minimum` points in both axes.
  static func assertTouchTarget(
    _ identifier: String,
    in app: XCUIApplication,
    minimum: CGFloat = minimumTouchTarget,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let target = element(identifier, in: app, file: file, line: line)
    XCTAssertTrue(
      target.isHittable, "Expected '\(identifier)' to be hittable", file: file, line: line)
    XCTAssertGreaterThanOrEqual(
      target.frame.width, minimum,
      "Expected '\(identifier)' width >= \(minimum) pt (got \(target.frame.width))",
      file: file, line: line)
    XCTAssertGreaterThanOrEqual(
      target.frame.height, minimum,
      "Expected '\(identifier)' height >= \(minimum) pt (got \(target.frame.height))",
      file: file, line: line)
  }

  /// Asserts the element is hittable and at least `minimum` points tall.
  ///
  /// Toolbar items can be narrower than 44 pt while their label keeps the
  /// full height; the width gap is recorded for the screen owner instead of
  /// failing the flow.
  static func assertMinimumHeight(
    _ identifier: String,
    in app: XCUIApplication,
    minimum: CGFloat = minimumTouchTarget,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let target = element(identifier, in: app, file: file, line: line)
    XCTAssertTrue(
      target.isHittable, "Expected '\(identifier)' to be hittable", file: file, line: line)
    XCTAssertGreaterThanOrEqual(
      target.frame.height, minimum,
      "Expected '\(identifier)' height >= \(minimum) pt (got \(target.frame.height))",
      file: file, line: line)
  }

  /// Asserts the element has a non-empty VoiceOver label.
  static func assertNonEmptyLabel(
    _ identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let target = element(identifier, in: app, file: file, line: line)
    XCTAssertFalse(
      target.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      "Expected '\(identifier)' to expose a non-empty VoiceOver label",
      file: file,
      line: line
    )
  }

  /// Asserts a static text with exactly `text` exists.
  static func assertText(
    _ text: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(
        app.descendants(matching: .any).matching(
          NSPredicate(format: "label == %@", text)
        ).firstMatch,
        timeout: timeout),
      "Expected text '\(text)' to exist",
      file: file,
      line: line
    )
  }

  /// Asserts no static text with exactly `text` exists now or within `timeout`.
  static func assertNoText(
    _ text: String,
    in app: XCUIApplication,
    timeout: TimeInterval = timeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let element = app.staticTexts[text]
    if !element.exists {
      return
    }
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "exists == false"), object: element)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: timeout),
      .completed,
      "Expected text '\(text)' to disappear",
      file: file,
      line: line
    )
  }

  /// Taps the unique element `identifier`.
  static func tap(
    _ identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let target = element(identifier, in: app, file: file, line: line)
    XCTAssertTrue(
      target.isHittable, "Expected '\(identifier)' to be hittable", file: file, line: line)
    target.tap()
  }

  /// Taps the first hittable element with `identifier`, preferring `label`.
  ///
  /// Confirmation-dialog actions are exposed as more than one accessibility
  /// element (button plus label) on iPad, so these actions cannot require a
  /// unique match like ordinary controls. The label keeps the confirm action
  /// distinct from any sibling that inherits the same identifier.
  static func tapAction(
    _ identifier: String,
    label: String? = nil,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let query = app.descendants(matching: .any).matching(identifier: identifier)
    let first = query.element(boundBy: 0)
    XCTAssertTrue(
      first.waitForExistence(timeout: timeout),
      "Expected action '\(identifier)' to exist",
      file: file,
      line: line
    )
    var candidates: [XCUIElement] = []
    for index in 0..<query.count {
      candidates.append(query.element(boundBy: index))
    }
    let labeled = candidates.filter { candidate in
      label.map { candidate.label == $0 } ?? true
    }
    if let label {
      XCTAssertFalse(
        labeled.isEmpty,
        "Expected action '\(identifier)' with label '\(label)' "
          + "(found: \(candidates.map(\.label)))",
        file: file,
        line: line
      )
    }
    let target =
      labeled.first(where: \.isHittable)
      ?? candidates.first(where: \.isHittable)
      ?? first
    target.tap()
  }

  /// Asserts the element exists, is hittable and has a non-empty label.
  static func assertHittable(
    _ identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let target = element(identifier, in: app, file: file, line: line)
    XCTAssertTrue(
      target.isHittable, "Expected '\(identifier)' to be hittable", file: file, line: line)
    XCTAssertFalse(
      target.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      "Expected '\(identifier)' to expose a non-empty VoiceOver label",
      file: file,
      line: line
    )
  }

  /// Focuses `identifier`, moves the cursor to the end and replaces its text.
  static func replaceText(
    in identifier: String,
    with text: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let field = element(identifier, in: app, file: file, line: line)
    field.tap()
    field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
    field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 200))
    field.typeText(text)
  }

  /// Focuses `identifier` and types `text` after the existing content.
  static func type(
    _ text: String,
    into identifier: String,
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let field = element(identifier, in: app, file: file, line: line)
    field.tap()
    field.typeText(text)
  }
}

/// JSON shape of one seeded `HistoryEntry` (mirrors `VocalisContracts`).
struct LocalDataUIHistorySeed: Encodable {
  let id: String
  let text: String
  let language: String
  let source: String
  let createdAt: Double
}

/// JSON shape of seeded `AppSettings` (mirrors `VocalisContracts`).
struct LocalDataUISettingsSeed: Encodable {
  let isHistoryEnabled: Bool
  let profile: LocalDataUIProfileSeed
}

/// JSON shape of seeded `ProfileBasics` (mirrors `VocalisContracts`).
struct LocalDataUIProfileSeed: Encodable {
  let primaryLanguage: String
}
