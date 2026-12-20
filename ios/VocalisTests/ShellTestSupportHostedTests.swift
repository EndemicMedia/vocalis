import VocalisContracts
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted tests for the V1-T09 shell test support inside the app host.
///
/// Proves the shared launch helpers select the same test-mode composition
/// the app target wires, and that the fakes and identifier constants are
/// usable from the hosted test bundle. Behavior of the fakes themselves is
/// covered by `VocalisTestSupportTests` at L1.
@MainActor
final class ShellTestSupportHostedTests: XCTestCase {
  func testCanonicalLaunchHelperComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis"] + ShellTestLaunch.canonicalArguments,
      environment: [:]
    )
    XCTAssertTrue(environment.isTestMode)
    XCTAssertTrue(environment.wiresOnlyAllowedServices)
    XCTAssertFalse(environment.services.isEmpty)
    for service in environment.services {
      XCTAssertEqual(service.origin, .fake)
    }
    // A4 ownership exception (A0): the wired services now include the V2
    // repository fakes, so assert the base fake plus the repositories.
    XCTAssertTrue(environment.services.contains { $0 is FakeAppService })
    XCTAssertNotNil(environment.phraseRepository)
    XCTAssertNotNil(environment.historyRepository)
    XCTAssertNotNil(environment.settingsRepository)
  }

  func testAliasLaunchHelperComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis"],
      environment: ShellTestLaunch.environment
    )
    XCTAssertTrue(environment.isTestMode)
    XCTAssertTrue(environment.wiresOnlyAllowedServices)
  }

  func testNoFlagsKeepLiveEnvironment() {
    let environment = AppComposition.makeEnvironment(arguments: ["Vocalis"], environment: [:])
    XCTAssertFalse(environment.isTestMode)
    XCTAssertEqual(environment.runMode, .live)
  }

  func testFakeShellDrivesSelectionAndStatusThroughExistential() {
    let presenter = ShellFixtures.makeStatusPresenter()
    let shell: any ShellViewModel = ShellFixtures.makeShell(statusPresenter: presenter)

    XCTAssertEqual(shell.selectedDestination, .home)
    for destination in AppDestination.allCases {
      shell.select(destination)
      XCTAssertEqual(shell.selectedDestination, destination)
    }
    shell.goHome()
    XCTAssertEqual(shell.selectedDestination, .home)

    shell.statusPresenter.present(ShellFixtures.errorMessage, retry: {})
    XCTAssertEqual(presenter.currentMessage, ShellFixtures.errorMessage)
    XCTAssertTrue(presenter.canRetry)
    shell.statusPresenter.retry()
    XCTAssertNil(presenter.currentMessage)
    XCTAssertEqual(presenter.retriedMessageIDs, [ShellFixtures.errorMessage.id])
  }

  func testTabAndScreenIdentifiersMatchAppShellConvention() {
    for destination in AppDestination.allCases {
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.tab(destination),
        "tab-\(destination.rawValue)"
      )
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.screen(destination),
        "screen-\(destination.rawValue)"
      )
    }
    XCTAssertEqual(ShellAccessibilityIdentifiers.placeholderRoot, "vocalis.placeholder.root")
  }
}
