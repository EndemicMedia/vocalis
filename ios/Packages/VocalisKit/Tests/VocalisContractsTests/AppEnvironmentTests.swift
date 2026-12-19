import Testing
import VocalisContracts

@Suite("LaunchOptions")
struct LaunchOptionsTests {
  @Test func noFlagsSelectsLive() {
    let options = LaunchOptions(arguments: ["/path/to/Vocalis"], environment: [:])
    #expect(options.runMode == .live)
  }

  @Test func testModeArgumentSelectsTest() {
    let options = LaunchOptions(
      arguments: ["/path/to/Vocalis", "--vocalis-test-mode"],
      environment: [:]
    )
    #expect(options.runMode == .test)
  }

  @Test func uiTestModeArgumentSelectsTest() {
    let options = LaunchOptions(arguments: ["/path/to/Vocalis", "UITEST_MODE=1"], environment: [:])
    #expect(options.runMode == .test)
  }

  @Test func uiTestModeEnvironmentSelectsTest() {
    let options = LaunchOptions(arguments: [], environment: ["UITEST_MODE": "1"])
    #expect(options.runMode == .test)
  }

  @Test(arguments: [
    (["--vocalis-test-mode=1"], [String: String]()),
    (["--VOCALIS-TEST-MODE"], [:]),
    (["UITEST_MODE=0"], [:]),
    (["UITEST_MODE"], [:]),
    ([], ["UITEST_MODE": "0"]),
    ([], ["UITEST_MODE": "true"]),
    ([], ["UITEST_MODE": ""]),
    ([], ["uitest_mode": "1"]),
  ])
  func nearMissFlagsKeepLive(arguments: [String], environment: [String: String]) {
    let options = LaunchOptions(arguments: arguments, environment: environment)
    #expect(options.runMode == .live)
  }

  @Test func flagNamesMatchDocumentedValues() {
    #expect(LaunchOptions.testModeArgument == "--vocalis-test-mode")
    #expect(LaunchOptions.testModeEnvironmentKey == "UITEST_MODE")
    #expect(LaunchOptions.testModeEnvironmentValue == "1")
  }
}

@Suite("AppEnvironment")
struct AppEnvironmentTests {
  @Test(arguments: AppRunMode.allCases)
  func storesRunMode(runMode: AppRunMode) {
    let environment = AppEnvironment(runMode: runMode)
    #expect(environment.runMode == runMode)
    #expect(environment.isTestMode == (runMode == .test))
  }

  @Test func testEnvironmentIsTestMode() {
    #expect(AppEnvironment.test.runMode == .test)
    #expect(AppEnvironment.test.isTestMode)
  }

  @Test func environmentFromTestLaunchIsTestMode() {
    let options = LaunchOptions(arguments: ["--vocalis-test-mode"], environment: [:])
    let environment = AppEnvironment(runMode: options.runMode)
    #expect(environment.isTestMode)
  }

  @Test func testModeAllowsFakesOnly() {
    #expect(AppRunMode.test.allows(.fake))
    #expect(!AppRunMode.test.allows(.live))
  }

  @Test func liveModeAllowsLiveServicesAndPlaceholders() {
    #expect(AppRunMode.live.allows(.live))
    #expect(AppRunMode.live.allows(.fake))
  }

  @Test func sendableValueTypeAdoptsAppService() {
    let service: any AppService = StubService(origin: .fake)
    #expect(service.origin == .fake)
    #expect(AppRunMode.test.allows(service.origin))
  }
}

private struct StubService: AppService {
  let origin: ServiceOrigin
}
