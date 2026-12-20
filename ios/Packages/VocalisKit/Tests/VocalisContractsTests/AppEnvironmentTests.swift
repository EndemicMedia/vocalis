import Testing
import VocalisContracts
import VocalisTestSupport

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

  @Test(arguments: AppRunMode.allCases)
  func defaultsToNoServices(runMode: AppRunMode) {
    let environment = AppEnvironment(runMode: runMode)
    #expect(environment.services.isEmpty)
    #expect(environment.disallowedServices.isEmpty)
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func storesServicesInWiringOrder() {
    let environment = AppEnvironment(
      runMode: .live,
      services: [
        StubService(origin: .live, name: "first"),
        StubService(origin: .fake, name: "second"),
      ]
    )
    let names = environment.services.compactMap { ($0 as? StubService)?.name }
    #expect(names == ["first", "second"])
  }

  @Test func testEnvironmentIsTestMode() {
    #expect(AppEnvironment.test.runMode == .test)
    #expect(AppEnvironment.test.isTestMode)
  }

  @Test func testEnvironmentWiresNothingAndPassesAudit() {
    #expect(AppEnvironment.test.services.isEmpty)
    #expect(AppEnvironment.test.wiresOnlyAllowedServices)
  }

  @Test func environmentFromTestLaunchIsTestMode() {
    let options = LaunchOptions(arguments: ["--vocalis-test-mode"], environment: [:])
    let environment = AppEnvironment(runMode: options.runMode)
    #expect(environment.isTestMode)
  }

  @Test func environmentFromDefaultLaunchIsLiveMode() {
    let options = LaunchOptions(arguments: ["/path/to/Vocalis"], environment: [:])
    let environment = AppEnvironment(runMode: options.runMode)
    #expect(!environment.isTestMode)
  }

  @Test func testModeWithFakesOnlyPassesAudit() {
    let environment = AppEnvironment(
      runMode: .test,
      services: [FakeAppService(), StubService(origin: .fake)]
    )
    #expect(environment.disallowedServices.isEmpty)
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func testModeRejectsLiveService() {
    let environment = AppEnvironment(
      runMode: .test,
      services: [
        FakeAppService(),
        StubService(origin: .live, name: "real"),
        StubService(origin: .fake, name: "fake"),
      ]
    )
    let disallowed = environment.disallowedServices.compactMap { ($0 as? StubService)?.name }
    #expect(disallowed == ["real"])
    #expect(!environment.wiresOnlyAllowedServices)
  }

  @Test func liveModeAcceptsLiveServicesAndPlaceholders() {
    let environment = AppEnvironment(
      runMode: .live,
      services: [StubService(origin: .live), StubService(origin: .fake)]
    )
    #expect(environment.disallowedServices.isEmpty)
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func testModeAllowsFakesOnly() {
    #expect(AppRunMode.test.allows(.fake))
    #expect(!AppRunMode.test.allows(.live))
  }

  @Test func liveModeAllowsLiveServicesAndPlaceholders() {
    #expect(AppRunMode.live.allows(.live))
    #expect(AppRunMode.live.allows(.fake))
  }

  @Test func repositoriesDefaultToNilWhenNotWired() {
    let environment = AppEnvironment(runMode: .test)
    #expect(environment.phraseRepository == nil)
    #expect(environment.historyRepository == nil)
    #expect(environment.settingsRepository == nil)
    #expect(AppEnvironment.test.phraseRepository == nil)
    #expect(AppEnvironment.test.services.isEmpty)
  }

  @Test func wiredRepositoriesAreStoredAndListedInServices() {
    let settings = FakeSettingsRepository()
    let environment = AppEnvironment(
      runMode: .test,
      phraseRepository: FakePhraseRepository(),
      historyRepository: FakeHistoryRepository(settings: settings),
      settingsRepository: settings
    )
    #expect(environment.phraseRepository is FakePhraseRepository)
    #expect(environment.historyRepository is FakeHistoryRepository)
    #expect(environment.settingsRepository is FakeSettingsRepository)
    #expect(
      environment.services.compactMap { String(reflecting: type(of: $0)) } == [
        "VocalisTestSupport.FakePhraseRepository",
        "VocalisTestSupport.FakeHistoryRepository",
        "VocalisTestSupport.FakeSettingsRepository",
      ])
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func testModeRejectsLiveRepositoryProperty() {
    let environment = AppEnvironment(
      runMode: .test,
      settingsRepository: LiveSettingsRepositoryStub()
    )
    #expect(!environment.wiresOnlyAllowedServices)
    #expect(environment.disallowedServices.count == 1)
  }

  @Test func sendableValueTypeAdoptsAppService() {
    let service: any AppService = StubService(origin: .fake)
    #expect(service.origin == .fake)
    #expect(AppRunMode.test.allows(service.origin))
  }
}

private struct StubService: AppService {
  let origin: ServiceOrigin
  var name = ""
}

/// Stands in for a real (non-fake) settings store; audit tests only (V2-T02).
private struct LiveSettingsRepositoryStub: SettingsRepository {
  var origin: ServiceOrigin { .live }

  func settings() async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setHistoryEnabled(_ isEnabled: Bool) async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }

  func setProfileBasics(_ profile: ProfileBasics) async throws(RepositoryError) -> AppSettings {
    throw .storageFailure
  }
}
