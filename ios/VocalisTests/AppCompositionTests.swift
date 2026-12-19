import SwiftUI
import XCTest

@testable import Vocalis

/// Hosted tests for the composition root in `AppComposition`.
final class AppCompositionTests: XCTestCase {
  func testNoFlagsComposeLiveEnvironment() {
    let environment = AppComposition.makeEnvironment(arguments: ["Vocalis"], environment: [:])
    XCTAssertFalse(environment.isTestMode)
    XCTAssertEqual(environment.runMode.rawValue, "live")
  }

  func testTestModeArgumentComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis", "--vocalis-test-mode"],
      environment: [:]
    )
    XCTAssertTrue(environment.isTestMode)
    XCTAssertEqual(environment.runMode.rawValue, "test")
  }

  func testUITestModeEnvironmentComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis"],
      environment: ["UITEST_MODE": "1"]
    )
    XCTAssertTrue(environment.isTestMode)
  }

  func testUITestModeArgumentComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis", "UITEST_MODE=1"],
      environment: [:]
    )
    XCTAssertTrue(environment.isTestMode)
  }

  func testOtherUITestModeValueKeepsLiveEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis"],
      environment: ["UITEST_MODE": "0"]
    )
    XCTAssertFalse(environment.isTestMode)
  }

  func testSwiftUIEnvironmentDefaultsToTestMode() {
    XCTAssertTrue(EnvironmentValues().appEnvironment.isTestMode)
  }
}
