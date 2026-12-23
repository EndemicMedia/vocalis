import XCTest

/// L5 accessibility smoke suite for the V1 app shell (FR-091..FR-093, NFR-030, NFR-047).
///
/// Runs under `scripts/ci/verify.sh L5`, `scripts/ci/verify.sh L4`, and
/// `scripts/e2e/run-v1-e2e.sh`. Captures screenshots at default and largest Dynamic
/// Type sizes for visual review and runs `performAccessibilityAudit()` across all
/// five destinations and portrait/landscape orientations.
///
/// Non-touch keyboard/Switch Control focus traversal (FR-094) and OS-level Reduce
/// Motion (FR-095) are not exercised here because freshly erased headless iPad
/// simulators have Full Keyboard Access disabled and do not honor launch-argument
/// Reduce Motion overrides; both are explicitly recorded as outstanding in
/// `docs/vocalis-ipad/evidence/V1-T11.md`.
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

    let screen = app.descendants(matching: .any)[ShellTestDestination.home.screenIdentifier]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(screen, timeout: ShellUITestSupport.launchTimeout),
      "Expected home screen '\(ShellTestDestination.home.screenIdentifier)'"
    )

    attachScreenshot(of: app, name: "l5-accessibility")
    try performAudit(of: app)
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
      try performAudit(of: app)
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
    let defaultBodyHeight = baselineApp.descendants(matching: .any).matching(
      identifier: ShellTestDestination.home.mountedContentIdentifier
    ).element(boundBy: 0).frame.height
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

    let ax5BodyHeight = app.descendants(matching: .any).matching(
      identifier: ShellTestDestination.home.mountedContentIdentifier
    ).element(boundBy: 0).frame.height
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
      try performAudit(of: app)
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
    try performAudit(of: app)

    ShellUITestSupport.rotate(to: .landscapeLeft, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)

    for destination: ShellTestDestination in [.phrases, .personalize, .settings] {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      try performAudit(of: app)
    }
    attachScreenshot(of: app, name: "l5-ax-landscape-settings")

    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .settings)
    ShellUITestSupport.assertScreenAccessibility(.settings, in: app)

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
    try performAudit(of: app)
  }

  @MainActor
  private func attachScreenshot(of app: XCUIApplication, name: String) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  /// Runs every audit type. The only ignored issue is `.dynamicType` on the
  /// expansion submit button: its label ("Show suggestions") is reported as not
  /// supporting Dynamic Type even though it uses a semantic text style,
  /// reproduced with bordered, plain and HStack labels and with the button
  /// enabled. The full Dynamic Type remediation is V8-T08; AX5 layout is still
  /// asserted by the hosted layout tests. An issue with no element is reported.
  @MainActor
  private func performAudit(of app: XCUIApplication) throws {
    try app.performAccessibilityAudit { issue in
      let isExempt =
        issue.auditType == .dynamicType
        && issue.element?.identifier == Self.dynamicTypeExemptIdentifier
      if !isExempt {
        // Name the element, which the failure message alone does not.
        print("Accessibility issue: \(issue.detailedDescription)")
        print(issue.element?.debugDescription ?? "no element")
      }
      return isExempt
    }
  }

  private static let dynamicTypeExemptIdentifier = "expansion-submit"
}
