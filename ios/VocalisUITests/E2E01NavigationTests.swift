import XCTest

/// E2E-01: top-level navigation across all five destinations and orientation smoke.
final class E2E01NavigationTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  override func tearDownWithError() throws {
    MainActor.assumeIsolated {
      XCUIDevice.shared.orientation = .portrait
    }
  }

  @MainActor
  func testNavigateAllTopLevelDestinationsAndReturnHome() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)

    // Launch lands on Communicate with all five tabs uniquely identifiable.
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)

    // Visit every non-home destination in display order, including Personalize placeholder.
    let tour: [ShellTestDestination] = [.phrases, .history, .personalize, .settings]
    for destination in tour {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertActiveScreen(destination, in: app)
    }

    // Return to Communicate and verify re-tapping the active tab stays stable.
    ShellUITestSupport.tapTab(.communicate, in: app)
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)

    ShellUITestSupport.tapTab(.communicate, in: app)
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)
  }

  @MainActor
  func testOrientationSmokeMidFlowPortraitLandscapePortrait() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)

    // Navigate to Phrases in portrait, then rotate mid-flow to landscape.
    ShellUITestSupport.tapTab(.phrases, in: app)
    ShellUITestSupport.assertActiveScreen(.phrases, in: app)

    ShellUITestSupport.rotate(to: .landscapeLeft, app: app, testCase: self)
    // Selection and unique identifiers survive rotation into landscape.
    ShellUITestSupport.assertActiveScreen(.phrases, in: app)

    // Continue navigating across remaining destinations in landscape.
    for destination: ShellTestDestination in [.history, .personalize, .settings] {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertActiveScreen(destination, in: app)
    }

    // Rotate mid-flow back to portrait while on Settings, then return home.
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertActiveScreen(.settings, in: app)

    ShellUITestSupport.tapTab(.communicate, in: app)
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)
  }
}
