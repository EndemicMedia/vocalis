import XCTest

/// L5 accessibility smoke suite for the V1 app shell (FR-091..FR-095, NFR-030, NFR-047).
///
/// Runs under `scripts/ci/verify.sh L5`, `scripts/ci/verify.sh L4`, and
/// `scripts/e2e/run-v1-e2e.sh`. Captures screenshots at default and largest Dynamic
/// Type sizes for visual review and runs `performAccessibilityAudit()` across all
/// five destinations, orientations, and accessibility configurations.
final class AccessibilitySmokeTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  override func tearDownWithError() throws {
    MainActor.assumeIsolated {
      XCUIDevice.shared.orientation = .portrait
    }
  }

  /// V0/L5 baseline: launch screen placeholder passes `performAccessibilityAudit()`.
  @MainActor
  func testPlaceholderAccessibilityAudit() throws {
    let app = ShellUITestSupport.launchInTestMode()

    let root = app.descendants(matching: .any)[ShellUITestIdentifiers.placeholderRoot]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(root, timeout: ShellUITestSupport.launchTimeout),
      "Expected placeholder root '\(ShellUITestIdentifiers.placeholderRoot)'"
    )

    attachScreenshot(of: app, name: "l5-accessibility")
    try app.performAccessibilityAudit()
  }

  /// Visits all five destinations (and returns home) checking VoiceOver labels,
  /// roles, unique `tab-*` and `screen-*` counts, >= 44 pt touch targets,
  /// clean launch status banner absence, and `performAccessibilityAudit()` on each screen.
  @MainActor
  func testAccessibilityAuditAndVoiceOverLabelsAcrossAllDestinations() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertNoStatusBannerPresent(in: app)

    let tour: [ShellTestDestination] = [
      .communicate,
      .phrases,
      .history,
      .personalize,
      .settings,
    ]
    for destination in tour {
      if destination != .home {
        ShellUITestSupport.tapTab(destination, in: app)
      }
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      attachScreenshot(of: app, name: "l5-ax-default-\(destination.rawValue)")
      try app.performAccessibilityAudit()
    }

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
  }

  /// Launches at the largest Dynamic Type category (`AccessibilityXXXL`), proves text
  /// actually scales beyond default size, and verifies all five destinations remain
  /// reachable, unclipped, uniquely identified, and clean under `performAccessibilityAudit()`.
  @MainActor
  func testDynamicTypeLargestSizeLayoutAndAuditAcrossAllDestinations() throws {
    let baselineApp = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: baselineApp, testCase: self)
    ShellUITestSupport.assertActiveScreen(.home, in: baselineApp)
    let defaultBodyHeight = baselineApp.staticTexts[
      ShellTestDestination.home.expectedPlaceholderBody
    ]
    .frame.height
    let defaultTabHeight = baselineApp.descendants(matching: .any)
      .matching(identifier: ShellTestDestination.home.tabIdentifier)
      .element(boundBy: 0)
      .frame.height
    baselineApp.terminate()

    let app = ShellUITestSupport.launchInTestMode(
      extraArguments: [
        ShellUITestIdentifiers.dynamicTypeCategoryFlag,
        ShellUITestIdentifiers.dynamicTypeLargestCategory,
      ]
    )
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertActiveScreen(.home, in: app)

    let ax5BodyHeight = app.staticTexts[ShellTestDestination.home.expectedPlaceholderBody]
      .frame.height
    let ax5TabHeight = app.descendants(matching: .any)
      .matching(identifier: ShellTestDestination.home.tabIdentifier)
      .element(boundBy: 0)
      .frame.height
    XCTAssertTrue(
      ax5BodyHeight > defaultBodyHeight || ax5TabHeight > defaultTabHeight,
      "Expected AccessibilityXXXL Dynamic Type to scale text beyond default size "
        + "(body: \(ax5BodyHeight) vs \(defaultBodyHeight), tab: \(ax5TabHeight) vs \(defaultTabHeight))"
    )

    for destination in ShellTestDestination.allCases {
      if destination != .home {
        ShellUITestSupport.tapTab(destination, in: app)
      }
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      attachScreenshot(of: app, name: "l5-ax-ax5-\(destination.rawValue)")
      try app.performAccessibilityAudit()
    }

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertActiveScreen(.home, in: app)
  }

  /// Verifies accessibility audit, unique tab/screen counts, VoiceOver labels,
  /// and touch targets across portrait and landscape orientations.
  @MainActor
  func testOrientationAccessibilityAuditPortraitAndLandscape() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
    try app.performAccessibilityAudit()

    ShellUITestSupport.rotate(to: .landscapeLeft, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)

    for destination: ShellTestDestination in [.phrases, .personalize, .settings] {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      try app.performAccessibilityAudit()
    }
    attachScreenshot(of: app, name: "l5-ax-landscape-settings")

    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .settings)
    ShellUITestSupport.assertScreenAccessibility(.settings, in: app)

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
    try app.performAccessibilityAudit()
  }

  /// Verifies deterministic focus traversal order across all five top-level
  /// navigation controls in display order and returning home.
  @MainActor
  func testFocusTraversalAcrossNavigationControls() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)

    ShellUITestSupport.assertNavigationFocusOrder(in: app)
    for destination in ShellTestDestination.allCases {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
    }

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
  }

  /// Launches with Reduce Motion preference flag alongside test mode (which also
  /// disables UIView animations), verifying immediate shell rendering, navigation
  /// across all destinations, clean status banner state, and accessibility audit.
  @MainActor
  func testReduceMotionLaunchAndNavigationSmoke() throws {
    let app = ShellUITestSupport.launchInTestMode(
      extraArguments: [
        ShellUITestIdentifiers.reduceMotionFlag,
        ShellUITestIdentifiers.reduceMotionEnabledValue,
      ]
    )
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)

    XCTAssertEqual(app.state, .runningForeground)
    ShellUITestSupport.assertNoStatusBannerPresent(in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)

    for destination: ShellTestDestination in [.phrases, .history, .personalize, .settings, .home] {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
    }

    attachScreenshot(of: app, name: "l5-ax-reduce-motion")
    try app.performAccessibilityAudit()
  }

  @MainActor
  private func attachScreenshot(of app: XCUIApplication, name: String) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
