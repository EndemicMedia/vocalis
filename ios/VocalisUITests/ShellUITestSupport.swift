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
  case settings

  /// Destination shown at launch and reached when returning home.
  static let home: Self = .communicate

  /// Stable identifier of the place switcher item (`tab-<rawValue>`).
  var tabIdentifier: String {
    "tab-\(rawValue)"
  }

  /// Stable identifier of the destination root screen (`screen-<rawValue>`).
  var screenIdentifier: String {
    "screen-\(rawValue)"
  }

  /// Stable identifier of the V1-T07 placeholder body text (`placeholder-<rawValue>-body`).
  var placeholderBodyIdentifier: String {
    "placeholder-\(rawValue)-body"
  }

  /// Expected navigation-bar title, or for Settings the screen's own heading.
  var expectedNavigationTitle: String {
    expectedTitle
  }

  /// Expected English tab/screen title from `VocalisDesignSystem` `Localizable.strings`.
  var expectedTitle: String {
    switch self {
    case .communicate:
      return "Talk"
    case .phrases:
      return "Phrases"
    case .history:
      return "History"
    case .settings:
      return "Settings"
    }
  }

  /// Whether a real V2 screen replaced the V1 placeholder in this destination.
  ///
  /// Every place has its real screen; none shows the placeholder body or the
  /// coming-soon copy.
  var hostsMountedLocalDataScreen: Bool {
    true
  }

  /// Identifier of the stable content state a mounted screen shows on a
  /// fresh test-mode launch (empty in-memory store, history enabled).
  var mountedContentIdentifier: String {
    switch self {
    case .communicate:
      return "talk-type"
    case .phrases:
      return "phrases-empty"
    case .history:
      return "history-empty"
    case .settings:
      return "settings-section-conversation"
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
  static let statusDismiss = "shell-status-dismiss"
  static let statusRetry = "shell-status-retry"

  /// V1-T08 `StatusBannerIdentifier` constants (used once A0 wires `StatusBannerHost`).
  static let featureStatusBanner = "status-banner"
  static let featureStatusMessage = "status-banner-message"
  static let featureStatusDismiss = "status-banner-dismiss"
  static let featureStatusRetry = "status-banner-retry"

  /// All status banner element identifiers (interim `ShellStatusBar` and V1-T08 `StatusBanner`).
  static let allStatusBannerIdentifiers: [String] = [
    statusBanner,
    statusDismiss,
    statusRetry,
    featureStatusBanner,
    featureStatusMessage,
    featureStatusDismiss,
    featureStatusRetry,
  ]

  /// Launch argument pair that requests the largest Dynamic Type category in UIKit/SwiftUI.
  static let dynamicTypeCategoryFlag = "-UIPreferredContentSizeCategoryName"
  static let dynamicTypeLargestCategory = "UICTContentSizeCategoryAccessibilityXXXL"
}

/// Shared navigation and assertion helpers for E2E-00, E2E-01, and L5 accessibility tests.
@MainActor
enum ShellUITestSupport {
  static let defaultTimeout: TimeInterval = 5
  static let launchTimeout: TimeInterval = 10
  static let minimumTouchTargetSize: CGFloat = 44

  /// Launches the app deterministically in test mode using the canonical flag.
  static func launchInTestMode(
    extraArguments: [String] = [],
    environment: [String: String] = [:]
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [ShellUITestIdentifiers.testModeArgument] + extraArguments
    if !environment.isEmpty {
      app.launchEnvironment = environment
    }
    app.launch()
    return app
  }

  /// Returns `true` immediately when `element` already exists, avoiding `waitForExistence`'s
  /// 1-second initial poll interval while still waiting up to `timeout` when needed.
  static func ensureExists(_ element: XCUIElement, timeout: TimeInterval = defaultTimeout) -> Bool {
    element.exists || element.waitForExistence(timeout: timeout)
  }

  /// Asserts that all four top-level `tab-*` identifiers exist with exactly one match each.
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

    if destination.hostsMountedLocalDataScreen {
      let content = app.descendants(matching: .any).matching(
        identifier: destination.mountedContentIdentifier)
      XCTAssertTrue(
        ensureExists(content.element(boundBy: 0), timeout: timeout),
        "Expected mounted content '\(destination.mountedContentIdentifier)' "
          + "for '\(destination.rawValue)' to be visible",
        file: file,
        line: line
      )
    } else {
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

  /// Verifies `destination` became the active place, tapping its tab once more
  /// if the first tap landed while a fresh launch was still settling.
  static func ensureActiveScreen(
    _ destination: ShellTestDestination,
    in app: XCUIApplication,
    retryTap: Bool = false,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let screen = app.descendants(matching: .any)
      .matching(identifier: destination.screenIdentifier)
      .element(boundBy: 0)
    if ensureExists(screen, timeout: timeout) { return }
    XCTAssertTrue(
      retryTap,
      "Expected screen '\(destination.screenIdentifier)' after tapping its tab",
      file: file,
      line: line
    )
    tapTab(destination, in: app, file: file, line: line)
    XCTAssertTrue(
      ensureExists(screen, timeout: timeout),
      "Expected screen '\(destination.screenIdentifier)' after a second tab tap",
      file: file,
      line: line
    )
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

    let homeTab = app.descendants(matching: .any)
      .matching(identifier: ShellTestDestination.home.tabIdentifier)
      .element(boundBy: 0)

    let settled: () -> Bool = {
      let frame = app.frame
      guard frame.width > 0, frame.height > 0 else {
        return false
      }
      let orientationMatches =
        expectsLandscape ? frame.width > frame.height : frame.height > frame.width
      guard orientationMatches else {
        return false
      }
      guard homeTab.exists, homeTab.isHittable else {
        return false
      }
      let tabFrame = homeTab.frame
      return tabFrame.width >= minimumTouchTargetSize
        && tabFrame.height >= minimumTouchTargetSize
        && tabFrame.minX >= frame.minX - 0.5
        && tabFrame.maxX <= frame.maxX + 0.5
        && tabFrame.minY >= frame.minY - 0.5
        && tabFrame.maxY <= frame.maxY + 0.5
    }

    if settled() {
      return
    }

    let predicate = NSPredicate { _, _ in
      settled()
    }
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: app)
    let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
    XCTAssertEqual(
      result,
      .completed,
      "Timed out waiting for app frame and navigation layout to settle in \(expectsLandscape ? "landscape" : "portrait")",
      file: file,
      line: line
    )
  }

  /// Asserts that no status banner element (interim `ShellStatusBar` or V1-T08 `StatusBanner`)
  /// is spuriously visible on clean launch.
  static func assertNoStatusBannerPresent(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    for identifier in ShellUITestIdentifiers.allStatusBannerIdentifiers {
      let query = app.descendants(matching: .any).matching(identifier: identifier)
      XCTAssertEqual(
        query.count,
        0,
        "Expected no status banner element '\(identifier)' on clean launch",
        file: file,
        line: line
      )
    }
  }

  /// Asserts accessibility properties for every top-level navigation item:
  /// unique `tab-*` count, button role, non-empty VoiceOver label matching the localized
  /// title, enabled state, >= 44 pt touch target, bounds inside app frame, exact selection,
  /// and deterministic spatial display order without overlapping frames.
  static func assertTabAccessibility(
    in app: XCUIApplication,
    activeDestination: ShellTestDestination,
    minimumTouchTarget: CGFloat = minimumTouchTargetSize,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let appFrame = app.frame
    XCTAssertGreaterThan(
      appFrame.width, 0, "Expected non-empty app frame width", file: file, line: line)
    XCTAssertGreaterThan(
      appFrame.height, 0, "Expected non-empty app frame height", file: file, line: line)

    // A rotation animation can still be settling when this runs right after
    // `rotate`; wait until the navigation items are inside the window instead
    // of sampling one transient frame.
    let homeTab = app.descendants(matching: .any)
      .matching(identifier: ShellTestDestination.home.tabIdentifier)
      .element(boundBy: 0)
    let settled = NSPredicate { _, _ in
      let frame = homeTab.frame
      return frame.width > 0 && frame.height > 0
        && frame.minX >= appFrame.minX - 0.5
        && frame.maxX <= appFrame.maxX + 0.5
        && frame.minY >= appFrame.minY - 0.5
        && frame.maxY <= appFrame.maxY + 0.5
    }
    _ = XCTWaiter.wait(
      for: [XCTNSPredicateExpectation(predicate: settled, object: app)], timeout: timeout)

    var frames: [(ShellTestDestination, CGRect)] = []
    for destination in ShellTestDestination.allCases {
      let query = app.descendants(matching: .any).matching(identifier: destination.tabIdentifier)
      let tab = query.element(boundBy: 0)
      XCTAssertTrue(
        ensureExists(tab, timeout: timeout),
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
      XCTAssertTrue(
        tab.isEnabled,
        "Expected tab '\(destination.tabIdentifier)' to be enabled",
        file: file,
        line: line
      )
      XCTAssertEqual(
        tab.elementType,
        .button,
        "Expected tab '\(destination.tabIdentifier)' to expose Button accessibility role",
        file: file,
        line: line
      )
      XCTAssertEqual(
        tab.label,
        destination.expectedTitle,
        "Expected tab '\(destination.tabIdentifier)' VoiceOver label to match '\(destination.expectedTitle)'",
        file: file,
        line: line
      )
      XCTAssertEqual(
        tab.isSelected,
        destination == activeDestination,
        "Expected tab '\(destination.tabIdentifier)' selected state to be \(destination == activeDestination)",
        file: file,
        line: line
      )

      let frame = tab.frame
      frames.append((destination, frame))
      XCTAssertGreaterThanOrEqual(
        frame.width,
        minimumTouchTarget,
        "Expected tab '\(destination.tabIdentifier)' width >= \(minimumTouchTarget) pt (got \(frame.width))",
        file: file,
        line: line
      )
      XCTAssertGreaterThanOrEqual(
        frame.height,
        minimumTouchTarget,
        "Expected tab '\(destination.tabIdentifier)' height >= \(minimumTouchTarget) pt (got \(frame.height))",
        file: file,
        line: line
      )
      XCTAssertGreaterThanOrEqual(
        frame.minX,
        appFrame.minX - 1,
        "Expected tab '\(destination.tabIdentifier)' not to clip past leading edge (\(frame) vs \(appFrame))",
        file: file,
        line: line
      )
      XCTAssertLessThanOrEqual(
        frame.maxX,
        appFrame.maxX + 1,
        "Expected tab '\(destination.tabIdentifier)' not to clip past trailing edge (\(frame) vs \(appFrame))",
        file: file,
        line: line
      )
      XCTAssertGreaterThanOrEqual(
        frame.minY,
        appFrame.minY - 1,
        "Expected tab '\(destination.tabIdentifier)' not to clip past top edge (\(frame) vs \(appFrame))",
        file: file,
        line: line
      )
      XCTAssertLessThanOrEqual(
        frame.maxY,
        appFrame.maxY + 1,
        "Expected tab '\(destination.tabIdentifier)' not to clip past bottom edge (\(frame) vs \(appFrame))",
        file: file,
        line: line
      )
    }

    assertMonotonicNonOverlappingFrames(frames, file: file, line: line)
  }

  /// Asserts accessibility and non-clipping layout for the active destination screen:
  /// unique `screen-*` match, zero inactive `screen-*` elements, readable navigation title,
  /// distinct placeholder copy inside the window bounds, and no horizontal overflow.
  static func assertScreenAccessibility(
    _ destination: ShellTestDestination,
    in app: XCUIApplication,
    timeout: TimeInterval = defaultTimeout,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let screenQuery = app.descendants(matching: .any).matching(
      identifier: destination.screenIdentifier
    )
    let screen = screenQuery.element(boundBy: 0)
    XCTAssertTrue(
      ensureExists(screen, timeout: timeout),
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

    let screenFrame = screen.frame
    XCTAssertGreaterThan(
      screenFrame.width,
      0,
      "Expected non-empty destination frame width for '\(destination.screenIdentifier)'",
      file: file,
      line: line
    )
    XCTAssertGreaterThan(
      screenFrame.height,
      0,
      "Expected non-empty destination frame height for '\(destination.screenIdentifier)'",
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

    let appFrame = app.frame
    if destination == .settings {
      // Settings draws its own large heading instead of a bar title.
      let heading = app.staticTexts["screen-settings-title"]
      XCTAssertTrue(
        ensureExists(heading, timeout: timeout),
        "Expected the Settings heading",
        file: file,
        line: line
      )
      XCTAssertEqual(
        heading.label, destination.expectedNavigationTitle, file: file, line: line)
    } else {
      let navBar = app.navigationBars[destination.expectedNavigationTitle]
      XCTAssertTrue(
        ensureExists(navBar, timeout: timeout),
        "Expected navigation bar with title '\(destination.expectedNavigationTitle)' for '\(destination.rawValue)'",
        file: file,
        line: line
      )
    }

    if destination.hostsMountedLocalDataScreen {
      let content = app.descendants(matching: .any).matching(
        identifier: destination.mountedContentIdentifier)
      let contentElement = content.element(boundBy: 0)
      XCTAssertTrue(
        ensureExists(contentElement, timeout: timeout),
        "Expected mounted content '\(destination.mountedContentIdentifier)' "
          + "for '\(destination.rawValue)' to be visible",
        file: file,
        line: line
      )
      // `.contain` containers expose no label of their own; their controls
      // carry the VoiceOver labels and the E2E flows assert those directly.
      let contentFrame = contentElement.frame
      XCTAssertGreaterThan(
        contentFrame.height,
        0,
        "Expected non-zero height for '\(destination.mountedContentIdentifier)'",
        file: file,
        line: line
      )
      XCTAssertGreaterThanOrEqual(
        contentFrame.minX,
        screenFrame.minX - 1,
        "Expected '\(destination.mountedContentIdentifier)' not to overflow destination leading edge "
          + "(\(contentFrame) vs \(screenFrame))",
        file: file,
        line: line
      )
      XCTAssertLessThanOrEqual(
        contentFrame.maxX,
        screenFrame.maxX + 1,
        "Expected '\(destination.mountedContentIdentifier)' not to overflow destination trailing edge "
          + "(\(contentFrame) vs \(screenFrame))",
        file: file,
        line: line
      )
      return
    }

    let body = app.staticTexts[destination.expectedPlaceholderBody]
    XCTAssertTrue(
      ensureExists(body, timeout: timeout),
      "Expected placeholder body for '\(destination.rawValue)' to be visible",
      file: file,
      line: line
    )
    XCTAssertFalse(
      body.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      "Expected non-empty VoiceOver label on placeholder body for '\(destination.rawValue)'",
      file: file,
      line: line
    )
    let bodyFrame = body.frame
    XCTAssertGreaterThan(
      bodyFrame.height,
      0,
      "Expected non-zero placeholder body height for '\(destination.rawValue)'",
      file: file,
      line: line
    )
    XCTAssertGreaterThanOrEqual(
      bodyFrame.minX,
      screenFrame.minX - 1,
      "Expected placeholder body for '\(destination.rawValue)' not to overflow destination leading edge "
        + "(\(bodyFrame) vs \(screenFrame))",
      file: file,
      line: line
    )
    XCTAssertLessThanOrEqual(
      bodyFrame.maxX,
      screenFrame.maxX + 1,
      "Expected placeholder body for '\(destination.rawValue)' not to overflow destination trailing edge "
        + "(\(bodyFrame) vs \(screenFrame))",
      file: file,
      line: line
    )
    XCTAssertGreaterThanOrEqual(
      bodyFrame.minX,
      appFrame.minX - 1,
      "Expected placeholder body for '\(destination.rawValue)' not to clip past window leading edge "
        + "(\(bodyFrame) vs \(appFrame))",
      file: file,
      line: line
    )
    XCTAssertLessThanOrEqual(
      bodyFrame.maxX,
      appFrame.maxX + 1,
      "Expected placeholder body for '\(destination.rawValue)' not to clip past window trailing edge "
        + "(\(bodyFrame) vs \(appFrame))",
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
    let comingSoonFrame = comingSoon.frame
    XCTAssertGreaterThan(
      comingSoonFrame.height,
      0,
      "Expected non-zero coming-soon height for '\(destination.rawValue)'",
      file: file,
      line: line
    )
    XCTAssertGreaterThanOrEqual(
      comingSoonFrame.minX,
      screenFrame.minX - 1,
      "Expected coming-soon copy for '\(destination.rawValue)' not to overflow destination leading edge "
        + "(\(comingSoonFrame) vs \(screenFrame))",
      file: file,
      line: line
    )
    XCTAssertLessThanOrEqual(
      comingSoonFrame.maxX,
      screenFrame.maxX + 1,
      "Expected coming-soon copy for '\(destination.rawValue)' not to overflow destination trailing edge "
        + "(\(comingSoonFrame) vs \(screenFrame))",
      file: file,
      line: line
    )
    XCTAssertGreaterThanOrEqual(
      comingSoonFrame.minX,
      appFrame.minX - 1,
      "Expected coming-soon copy for '\(destination.rawValue)' not to clip past window leading edge "
        + "(\(comingSoonFrame) vs \(appFrame))",
      file: file,
      line: line
    )
    XCTAssertLessThanOrEqual(
      comingSoonFrame.maxX,
      appFrame.maxX + 1,
      "Expected coming-soon copy for '\(destination.rawValue)' not to clip past window trailing edge "
        + "(\(comingSoonFrame) vs \(appFrame))",
      file: file,
      line: line
    )
  }

  private static func assertMonotonicNonOverlappingFrames(
    _ frames: [(ShellTestDestination, CGRect)],
    file: StaticString,
    line: UInt
  ) {
    guard frames.count == ShellTestDestination.allCases.count else {
      XCTFail("Expected frames for all destinations", file: file, line: line)
      return
    }

    // Large text in a tall window shows the places two by two, read row by row.
    let isGrid =
      abs(frames[0].1.midY - frames[1].1.midY) < 1
      && frames[2].1.midY - frames[0].1.midY > 1
    if isGrid {
      let rows = [(frames[0], frames[1]), (frames[2], frames[3])]
      for (leading, trailing) in rows {
        XCTAssertEqual(
          leading.1.midY, trailing.1.midY, accuracy: 1,
          "Expected '\(leading.0.tabIdentifier)' and '\(trailing.0.tabIdentifier)' in one row",
          file: file, line: line)
        XCTAssertLessThanOrEqual(
          leading.1.maxX - trailing.1.minX, 2,
          "Expected '\(leading.0.tabIdentifier)' before '\(trailing.0.tabIdentifier)'",
          file: file, line: line)
      }
      XCTAssertLessThanOrEqual(
        max(frames[0].1.maxY, frames[1].1.maxY) - min(frames[2].1.minY, frames[3].1.minY), 2,
        "Expected the second row below the first", file: file, line: line)
      return
    }

    let firstFrame = frames[0].1
    let lastFrame = frames[frames.count - 1].1
    let isVerticalList = (lastFrame.midY - firstFrame.midY) > (lastFrame.midX - firstFrame.midX)

    for index in 1..<frames.count {
      let (previousDest, previousFrame) = frames[index - 1]
      let (currentDest, currentFrame) = frames[index]
      if isVerticalList {
        XCTAssertLessThan(
          previousFrame.midY,
          currentFrame.midY,
          "Expected '\(previousDest.tabIdentifier)' above '\(currentDest.tabIdentifier)' in column display order "
            + "(\(previousFrame) vs \(currentFrame))",
          file: file,
          line: line
        )
        let verticalOverlap = previousFrame.maxY - currentFrame.minY
        XCTAssertLessThanOrEqual(
          verticalOverlap,
          2,
          "Expected non-overlapping vertical bounds between '\(previousDest.tabIdentifier)' and "
            + "'\(currentDest.tabIdentifier)' (\(previousFrame) vs \(currentFrame))",
          file: file,
          line: line
        )
      } else {
        XCTAssertLessThan(
          previousFrame.midX,
          currentFrame.midX,
          "Expected '\(previousDest.tabIdentifier)' before '\(currentDest.tabIdentifier)' in bar display order "
            + "(\(previousFrame) vs \(currentFrame))",
          file: file,
          line: line
        )
        let horizontalOverlap = previousFrame.maxX - currentFrame.minX
        XCTAssertLessThanOrEqual(
          horizontalOverlap,
          2,
          "Expected non-overlapping horizontal bounds between '\(previousDest.tabIdentifier)' and "
            + "'\(currentDest.tabIdentifier)' (\(previousFrame) vs \(currentFrame))",
          file: file,
          line: line
        )
      }
    }
  }
}
