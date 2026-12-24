import XCTest

/// E2E-01: top-level navigation across the four places, Urgent and orientation smoke.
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

    // Launch lands on Communicate with all four places uniquely identifiable.
    ShellUITestSupport.assertActiveScreen(.communicate, in: app)

    // Visit every non-home destination in display order.
    let tour: [ShellTestDestination] = [.phrases, .history, .settings]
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
  func testUrgentOpensOverAnyPlaceAndCloseReturnsToIt() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)

    // History first: an urgent sentence is recorded there, so History has its
    // empty content only until the first tile is tapped.
    let places: [ShellTestDestination] = [.history, .communicate, .phrases, .settings]
    XCTAssertEqual(Set(places), Set(ShellTestDestination.allCases))
    for destination in places {
      ShellUITestSupport.tapTab(destination, in: app)
      let urgent = app.buttons["urgent-button"]
      XCTAssertTrue(ShellUITestSupport.ensureExists(urgent))
      XCTAssertEqual(urgent.label, "Urgent")
      urgent.tap()

      let board = app.descendants(matching: .any)["urgent-board"]
      XCTAssertTrue(ShellUITestSupport.ensureExists(board))
      // The canvas under the stage is hidden from assistive technology.
      LocalDataUITest.assertAbsent(destination.tabIdentifier, in: app)
      let tile = app.buttons.matching(
        NSPredicate(format: "identifier BEGINSWITH %@", "urgent-phrase-")
      ).firstMatch
      XCTAssertTrue(ShellUITestSupport.ensureExists(tile))
      tile.tap()
      XCTAssertTrue(board.exists, "The board stays open after speaking")
      XCTAssertTrue(app.buttons["urgent-stop"].isHittable)

      app.buttons["urgent-close"].tap()
      ShellUITestSupport.assertActiveScreen(destination, in: app)
    }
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
    for destination: ShellTestDestination in [.history, .settings] {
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
