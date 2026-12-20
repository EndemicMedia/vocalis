import SwiftUI
import VocalisContracts
import XCTest

@testable import Vocalis

/// Hosted tests for the composition root in `AppComposition`.
final class AppCompositionTests: XCTestCase {
  private let testSupportModulePrefix = "VocalisTestSupport."

  func testNoFlagsComposeLiveEnvironment() {
    let environment = AppComposition.makeEnvironment(arguments: ["Vocalis"], environment: [:])
    XCTAssertFalse(environment.isTestMode)
    XCTAssertEqual(environment.runMode, .live)
  }

  func testTestModeArgumentComposesTestEnvironment() {
    let environment = AppComposition.makeEnvironment(
      arguments: ["Vocalis", "--vocalis-test-mode"],
      environment: [:]
    )
    XCTAssertTrue(environment.isTestMode)
    XCTAssertEqual(environment.runMode, .test)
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

  func testLaunchOptionsSelectComposition() {
    for runMode in AppRunMode.allCases {
      let environment = AppComposition.makeEnvironment(options: LaunchOptions(runMode: runMode))
      XCTAssertEqual(environment.runMode, runMode)
    }
  }

  func testDefaultLiveEnvironmentWiresPlaceholderServices() {
    let environment = AppComposition.makeEnvironment(options: LaunchOptions(runMode: .live))
    XCTAssertFalse(environment.services.isEmpty)
    XCTAssertTrue(environment.wiresOnlyAllowedServices)
    for service in environment.services {
      XCTAssertTrue(service is PlaceholderAppService, typeName(of: service))
      XCTAssertEqual(service.origin, .fake, typeName(of: service))
    }
  }

  func testTestModeFlagsWireOnlyFakesFromTestSupport() {
    let launches: [(arguments: [String], environment: [String: String])] = [
      (["Vocalis", "--vocalis-test-mode"], [:]),
      (["Vocalis", "UITEST_MODE=1"], [:]),
      (["Vocalis"], ["UITEST_MODE": "1"]),
    ]
    for launch in launches {
      let environment = AppComposition.makeEnvironment(
        arguments: launch.arguments,
        environment: launch.environment
      )
      XCTAssertTrue(environment.isTestMode)
      XCTAssertFalse(environment.services.isEmpty)
      XCTAssertTrue(environment.wiresOnlyAllowedServices)
      for service in environment.services {
        let name = typeName(of: service)
        XCTAssertEqual(service.origin, .fake, name)
        XCTAssertTrue(name.hasPrefix(testSupportModulePrefix), name)
        XCTAssertFalse(service is PlaceholderAppService, name)
      }
    }
  }

  func testTestCompositionWiresOnlyFakesFromTestSupport() {
    let environment = TestComposition.makeEnvironment()
    XCTAssertEqual(environment.runMode, .test)
    XCTAssertTrue(environment.wiresOnlyAllowedServices)
    XCTAssertEqual(
      environment.services.map(typeName(of:)),
      ["VocalisTestSupport.FakeAppService"]
    )
  }

  func testLiveCompositionWiresNoTestSupportType() {
    let environment = LiveComposition.makeEnvironment()
    XCTAssertEqual(environment.runMode, .live)
    for service in environment.services {
      let name = typeName(of: service)
      XCTAssertFalse(name.hasPrefix(testSupportModulePrefix), name)
    }
  }

  func testAuditKeepsValidEnvironments() {
    let live = AppComposition.audited(LiveComposition.makeEnvironment())
    XCTAssertEqual(live.runMode, .live)
    XCTAssertEqual(live.services.count, LiveComposition.makeEnvironment().services.count)

    let test = AppComposition.audited(TestComposition.makeEnvironment())
    XCTAssertEqual(test.runMode, .test)
    XCTAssertEqual(test.services.count, TestComposition.makeEnvironment().services.count)
  }

  func testAuditFailsClosedOnLiveServiceInTestMode() {
    let unsafe = AppEnvironment(runMode: .test, services: [RealServiceStub()])
    XCTAssertFalse(unsafe.wiresOnlyAllowedServices)

    let audited = AppComposition.audited(unsafe)
    XCTAssertTrue(audited.isTestMode)
    XCTAssertTrue(audited.services.isEmpty)
    XCTAssertTrue(audited.wiresOnlyAllowedServices)
  }

  func testAuditKeepsLiveServiceInLiveMode() {
    let audited = AppComposition.audited(
      AppEnvironment(runMode: .live, services: [RealServiceStub()])
    )
    XCTAssertEqual(audited.runMode, .live)
    XCTAssertEqual(audited.services.map(\.origin), [.live])
  }

  func testSwiftUIEnvironmentDefaultsToTestMode() {
    let values = EnvironmentValues()
    XCTAssertTrue(values.appEnvironment.isTestMode)
    XCTAssertTrue(values.appEnvironment.wiresOnlyAllowedServices)
  }

  func testSwiftUIEnvironmentCarriesInjectedEnvironment() {
    var values = EnvironmentValues()
    values.appEnvironment = AppComposition.makeEnvironment(options: LaunchOptions(runMode: .live))
    XCTAssertEqual(values.appEnvironment.runMode, .live)
    XCTAssertFalse(values.appEnvironment.services.isEmpty)
  }

  private func typeName(of service: any AppService) -> String {
    String(reflecting: type(of: service))
  }
}

/// Stands in for a real service; only the audit tests use it.
private struct RealServiceStub: AppService {
  var origin: ServiceOrigin { .live }
}
