import XCTest

/// Top-level shell destinations in frozen display order.
///
/// Mirrors `AppDestination` in `VocalisContracts` and `ShellAccessibilityIdentifiers`
/// in `VocalisTestSupport`. `VocalisUITests` does not link `VocalisTestSupport` yet
/// in `ios/project.yml` (A0-owned), so these literals are pinned here until A0 adds
/// the package dependency.
enum ShellTestDestination: String, CaseIterable, Sendable {
  case communicate
  case phrases
  case history
  case personalize
  case settings

  /// Destination shown at launch and reached when returning home.
  static let home: Self = .communicate

  /// Stable identifier of the sidebar row or compact bar button (`tab-<rawValue>`).
  var tabIdentifier: String {
    "tab-\(rawValue)"
  }

  /// Stable identifier of the destination root screen (`screen-<rawValue>`).
  var screenIdentifier: String {
    "screen-\(rawValue)"
  }

  /// Expected English tab/screen title from `VocalisDesignSystem` `Localizable.strings`.
  var expectedTitle: String {
    switch self {
    case .communicate:
      return "Communicate"
    case .phrases:
      return "Phrases"
    case .history:
      return "History"
    case .personalize:
      return "Personalize"
    case .settings:
      return "Settings"
    }
  }

  /// Expected English placeholder body text from `VocalisDesignSystem` `Localizable.strings`.
  var expectedPlaceholderBody: String {
    switch self {
    case .communicate:
      return "Writing and speaking will be available here in a future version."
    case .phrases:
      return "Your saved phrases will be available here in a future version."
    case .history:
      return "Your recent phrases will be available here in a future version."
    case .personalize:
      return "Styles and vocabulary will be available here in a future version."
    case .settings:
      return "Settings will be available here in a future version."
    }
  }
}

/// Pinned accessibility identifiers and launch flags for shell UI tests.
///
/// Mirrors `ShellAccessibilityIdentifiers` and `ShellTestLaunch` in `VocalisTestSupport`.
/// Replace with direct imports once A0 links `VocalisTestSupport` to `VocalisUITests`.
enum ShellUITestIdentifiers: Sendable {
  static let testModeArgument = "--vocalis-test-mode"
  static let testModeAliasArgument = "UITEST_MODE=1"
  static let testModeEnvironmentKey = "UITEST_MODE"
  static let testModeEnvironmentValue = "1"

  static let placeholderRoot = "vocalis.placeholder.root"
  static let placeholderTitle = "vocalis.placeholder.title"
  static let placeholderTestMode = "vocalis.placeholder.testMode"
  static let comingSoonText = "Coming in a future version."

  static let statusBanner = "shell-status-banner"
}

/// Shared navigation and assertion helpers for E2E-00 and E2E-01 UI tests.
@MainActor
enum ShellUITestSupport {
  static let defaultTimeout: TimeInterval = 5
  static let launchTimeout: TimeInterval = 10

  /// Launches the app deterministically in test mode using the canonical flag.
  static func launchInTestMode() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [ShellUITestIdentifiers.testModeArgument]
    app.launch()
    return app
  }

  /// Returns `true` immediately when `element` already exists, avoiding `waitForExistence`'s
  /// 1-second initial poll interval while still waiting up to `timeout` when needed.
  static func ensureExists(_ element: XCUIElement, timeout: TimeInterval = defaultTimeout) -> Bool {
    element.exists || element.waitForExistence(timeout: timeout)
  }

  /// Asserts that all five top-level `tab-*` identifiers exist with exactly one match each.
  ///
  /// Uses `.matching(identifier:)` and asserts `.count == 1` instead of `.firstMatch`
  /// so duplicate accessibility elements fail loudly.
  static func assertUniqueTabElements(
    in app: XCUIApplication,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    for destination in ShellTestDestination.allCases {
      let query = app.descendants(matching: .any).matching(identifier: destination.tabIdentifier)
      XCTAssertTrue(
        ensureExists(query.element(boundBy: 0), timeout: timeout),
        "Expected tab '\(destination.tabIdentifier)' to exist",
        file: file,
        line: line
      )
      XCTAssertEqual(
        query.count,
        1,
        "Expected exactly one element with identifier '\(destination.tabIdentifier)'",
        file: file,
        line: line
      )
    }
  }

  /// Asserts that `destination` is the single active screen with unique `screen-*`
  /// and `tab-*` matches, expected selection state, and distinct placeholder content.
  static func assertActiveScreen(
    _ destination: ShellTestDestination,
    in app: XCUIApplication,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let screenQuery = app.descendants(matching: .any).matching(
      identifier: destination.screenIdentifier
    )
    XCTAssertTrue(
      ensureExists(screenQuery.element(boundBy: 0), timeout: timeout),
      "Expected active screen '\(destination.screenIdentifier)' to exist",
      file: file,
      line: line
    )
    XCTAssertEqual(
      screenQuery.count,
      1,
      "Expected exactly one element with identifier '\(destination.screenIdentifier)'",
      file: file,
      line: line
    )

    for other in ShellTestDestination.allCases where other != destination {
      let otherQuery = app.descendants(matching: .any).matching(identifier: other.screenIdentifier)
      XCTAssertEqual(
        otherQuery.count,
        0,
        "Expected inactive screen '\(other.screenIdentifier)' not to be present",
        file: file,
        line: line
      )
    }

    assertUniqueTabElements(in: app, timeout: timeout, file: file, line: line)

    let activeTab = app.descendants(matching: .any)
      .matching(identifier: destination.tabIdentifier)
      .element(boundBy: 0)
    XCTAssertTrue(
      activeTab.isSelected,
      "Expected active tab '\(destination.tabIdentifier)' to have Selected state",
      file: file,
      line: line
    )
    for other in ShellTestDestination.allCases where other != destination {
      let otherTab = app.descendants(matching: .any)
        .matching(identifier: other.tabIdentifier)
        .element(boundBy: 0)
      XCTAssertFalse(
        otherTab.isSelected,
        "Expected inactive tab '\(other.tabIdentifier)' not to be selected",
        file: file,
        line: line
      )
    }

    let body = app.staticTexts[destination.expectedPlaceholderBody]
    XCTAssertTrue(
      ensureExists(body, timeout: timeout),
      "Expected placeholder body for '\(destination.rawValue)' to be visible",
      file: file,
      line: line
    )
    let comingSoon = app.staticTexts[ShellUITestIdentifiers.comingSoonText]
    XCTAssertTrue(
      ensureExists(comingSoon, timeout: timeout),
      "Expected shared coming-soon copy to be visible on '\(destination.rawValue)'",
      file: file,
      line: line
    )
  }

  /// Taps the unique tab element for `destination`.
  static func tapTab(
    _ destination: ShellTestDestination,
    in app: XCUIApplication,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let query = app.descendants(matching: .any).matching(identifier: destination.tabIdentifier)
    let tab = query.element(boundBy: 0)
    XCTAssertTrue(
      ensureExists(tab, timeout: timeout),
      "Expected tab '\(destination.tabIdentifier)' to exist before tap",
      file: file,
      line: line
    )
    XCTAssertEqual(
      query.count,
      1,
      "Expected exactly one element with identifier '\(destination.tabIdentifier)' before tap",
      file: file,
      line: line
    )
    XCTAssertTrue(
      tab.isHittable,
      "Expected tab '\(destination.tabIdentifier)' to be hittable",
      file: file,
      line: line
    )
    tab.tap()
  }

  /// Rotates the simulated device and waits for the app window frame to reflect the orientation.
  static func rotate(
    to orientation: UIDeviceOrientation,
    app: XCUIApplication,
    testCase: XCTestCase,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let expectsLandscape = orientation.isLandscape
    if XCUIDevice.shared.orientation != orientation {
      XCUIDevice.shared.orientation = orientation
    }

    let currentFrame = app.frame
    let alreadyMatches =
      currentFrame.width > 0
      && currentFrame.height > 0
      && (expectsLandscape
        ? currentFrame.width > currentFrame.height
        : currentFrame.height > currentFrame.width)
    if alreadyMatches {
      return
    }

    let predicate = NSPredicate { _, _ in
      let frame = app.frame
      guard frame.width > 0, frame.height > 0 else {
        return false
      }
      return expectsLandscape ? frame.width > frame.height : frame.height > frame.width
    }
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: app)
    let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
    XCTAssertEqual(
      result,
      .completed,
      "Timed out waiting for app frame to settle in \(expectsLandscape ? "landscape" : "portrait")",
      file: file,
      line: line
    )
  }
}
