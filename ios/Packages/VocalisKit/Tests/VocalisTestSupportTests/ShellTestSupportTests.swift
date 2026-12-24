import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("ShellAccessibilityIdentifiers")
struct ShellAccessibilityIdentifierTests {
  @Test(arguments: AppDestination.allCases)
  func tabIdentifierMatchesFrozenConvention(destination: AppDestination) {
    #expect(ShellAccessibilityIdentifiers.tab(destination) == "tab-\(destination.rawValue)")
  }

  @Test(arguments: AppDestination.allCases)
  func screenIdentifierMatchesFrozenConvention(destination: AppDestination) {
    #expect(ShellAccessibilityIdentifiers.screen(destination) == "screen-\(destination.rawValue)")
  }

  @Test func statusAndPlaceholderIdentifiersMatchUILiterals() {
    // Pinned literally: VocalisUITests and the app shell use these strings
    // and cannot import this target, so a rename must fail here first.
    #expect(ShellAccessibilityIdentifiers.statusBanner == "shell-status-banner")
    #expect(ShellAccessibilityIdentifiers.statusDismiss == "shell-status-dismiss")
    #expect(ShellAccessibilityIdentifiers.statusRetry == "shell-status-retry")
    #expect(ShellAccessibilityIdentifiers.placeholderRoot == "vocalis.placeholder.root")
    #expect(ShellAccessibilityIdentifiers.placeholderTitle == "vocalis.placeholder.title")
    #expect(ShellAccessibilityIdentifiers.placeholderTestMode == "vocalis.placeholder.testMode")
  }

  @Test func allIdentifiersAreUniqueAndComplete() {
    let all = ShellAccessibilityIdentifiers.all
    #expect(all.count == 14)
    #expect(Set(all).count == all.count)
    for destination in AppDestination.allCases {
      #expect(all.contains(ShellAccessibilityIdentifiers.tab(destination)))
      #expect(all.contains(ShellAccessibilityIdentifiers.screen(destination)))
    }
  }
}

@Suite("ShellTestLaunch")
struct ShellTestLaunchTests {
  @Test func canonicalFlagSelectsTestMode() {
    #expect(ShellTestLaunch.canonicalArguments == ["--vocalis-test-mode"])
    #expect(ShellTestLaunch.makeOptions().runMode == .test)
  }

  @Test func aliasFlagAndEnvironmentSelectTestMode() {
    #expect(ShellTestLaunch.aliasArguments == ["UITEST_MODE=1"])
    #expect(ShellTestLaunch.environment == ["UITEST_MODE": "1"])
    let byArgument = ShellTestLaunch.makeOptions(
      arguments: ShellTestLaunch.aliasArguments,
      environment: [:]
    )
    let byEnvironment = ShellTestLaunch.makeOptions(
      arguments: [],
      environment: ShellTestLaunch.environment
    )
    #expect(byArgument.runMode == .test)
    #expect(byEnvironment.runMode == .test)
  }

  @Test(arguments: [
    ["--vocalis-test-mode=1"],
    ["UITEST_MODE=0"],
    [],
  ])
  func nearMissArgumentsKeepLiveMode(arguments: [String]) {
    #expect(ShellTestLaunch.makeOptions(arguments: arguments, environment: [:]).runMode == .live)
  }

  @Test func helpersDeriveFromLaunchOptionsContract() {
    #expect(ShellTestLaunch.canonicalArguments == [LaunchOptions.testModeArgument])
    #expect(
      ShellTestLaunch.aliasArguments.first
        == "\(LaunchOptions.testModeEnvironmentKey)=\(LaunchOptions.testModeEnvironmentValue)"
    )
    #expect(ShellTestLaunch.environment[LaunchOptions.testModeEnvironmentKey] == "1")
  }

  @Test func makeEnvironmentWiresOnlyFakesInTestMode() {
    let environment = ShellTestLaunch.makeEnvironment()
    #expect(environment.runMode == .test)
    #expect(environment.isTestMode)
    #expect(environment.wiresOnlyAllowedServices)
    #expect(environment.services.count == 1)
    #expect(environment.services.first is FakeAppService)
    #expect(environment.services.allSatisfy { $0.origin == .fake })
  }

  @Test func makeEnvironmentFromOptionsFollowsRunMode() {
    let test = ShellTestLaunch.makeEnvironment(options: ShellTestLaunch.makeOptions())
    #expect(test.isTestMode)
    #expect(test.wiresOnlyAllowedServices)

    let liveOptions = ShellTestLaunch.makeOptions(arguments: ["Vocalis"], environment: [:])
    let live = ShellTestLaunch.makeEnvironment(options: liveOptions)
    #expect(live.runMode == .live)
    #expect(live.services.isEmpty)
    #expect(live.wiresOnlyAllowedServices)
  }
}

@Suite("ShellFixtures")
struct ShellFixturesTests {
  @Test func messageIDsAreFixedAndUnique() {
    let messages = ShellFixtures.allMessages + [ShellFixtures.unavailableMessage]
    #expect(
      messages.map(\.id) == [
        ShellFixtures.infoMessageID, ShellFixtures.successMessageID,
        ShellFixtures.warningMessageID, ShellFixtures.errorMessageID,
        ShellFixtures.unavailableMessageID,
      ])
    #expect(Set(messages.map(\.id)).count == messages.count)
  }

  @Test func oneMessagePerSeverityInDeclarationOrder() {
    #expect(ShellFixtures.allMessages.map(\.severity) == StatusSeverity.allCases)
    #expect(
      ShellFixtures.allMessages.map(\.messageKey) == [
        "shell.status.generic.info", "shell.status.generic.success",
        "shell.status.generic.warning", "shell.status.generic.error",
      ])
  }

  @Test func unavailableMessageUsesWarningSeverityAndGenericKey() {
    #expect(ShellFixtures.unavailableMessage.severity == .warning)
    #expect(ShellFixtures.unavailableMessage.messageKey == "shell.status.generic.unavailable")
  }

  @Test func fixtureMessagesAreDeterministicAcrossAccess() {
    #expect(ShellFixtures.errorMessage == ShellFixtures.errorMessage)
    #expect(ShellFixtures.infoMessage.id == ShellFixtures.infoMessageID)
  }

  @Test func jsonFixtureMirrorsSwiftFixtures() throws {
    let fixture = try loadShellFixtureJSON()
    #expect(fixture.version == 1)
    #expect(fixture.launch.canonicalArgument == LaunchOptions.testModeArgument)
    #expect(fixture.launch.environmentKey == LaunchOptions.testModeEnvironmentKey)
    #expect(fixture.launch.environmentValue == LaunchOptions.testModeEnvironmentValue)
    #expect(fixture.launch.aliasArgument == ShellTestLaunch.aliasArguments.first)

    for destination in AppDestination.allCases {
      #expect(
        fixture.accessibilityIdentifiers.tabs[destination.rawValue]
          == ShellAccessibilityIdentifiers.tab(destination)
      )
      #expect(
        fixture.accessibilityIdentifiers.screens[destination.rawValue]
          == ShellAccessibilityIdentifiers.screen(destination)
      )
    }
    #expect(
      fixture.accessibilityIdentifiers.statusBanner == ShellAccessibilityIdentifiers.statusBanner)
    #expect(
      fixture.accessibilityIdentifiers.statusDismiss == ShellAccessibilityIdentifiers.statusDismiss)
    #expect(
      fixture.accessibilityIdentifiers.statusRetry == ShellAccessibilityIdentifiers.statusRetry)
    #expect(
      fixture.accessibilityIdentifiers.placeholderRoot
        == ShellAccessibilityIdentifiers.placeholderRoot)
    #expect(
      fixture.accessibilityIdentifiers.placeholderTitle
        == ShellAccessibilityIdentifiers.placeholderTitle)
    #expect(
      fixture.accessibilityIdentifiers.placeholderTestMode
        == ShellAccessibilityIdentifiers.placeholderTestMode)

    let swiftMessages = ShellFixtures.allMessages + [ShellFixtures.unavailableMessage]
    #expect(fixture.statusMessages.count == swiftMessages.count)
    for (jsonMessage, swiftMessage) in zip(fixture.statusMessages, swiftMessages) {
      #expect(jsonMessage.id == swiftMessage.id)
      #expect(jsonMessage.severity == swiftMessage.severity.rawValue)
      #expect(jsonMessage.messageKey == swiftMessage.messageKey)
    }
  }
}

private struct ShellFixtureJSON: Decodable {
  let version: Int
  let launch: Launch
  let accessibilityIdentifiers: Identifiers
  let statusMessages: [Message]

  struct Launch: Decodable {
    let canonicalArgument: String
    let aliasArgument: String
    let environmentKey: String
    let environmentValue: String
  }

  struct Identifiers: Decodable {
    let tabs: [String: String]
    let screens: [String: String]
    let statusBanner: String
    let statusDismiss: String
    let statusRetry: String
    let placeholderRoot: String
    let placeholderTitle: String
    let placeholderTestMode: String
  }

  struct Message: Decodable {
    let severity: String
    let id: UUID
    let messageKey: String
  }
}

private func loadShellFixtureJSON() throws -> ShellFixtureJSON {
  var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
  for _ in 0..<8 {
    let candidate = directory.appendingPathComponent("TestFixtures/shell/shell-fixtures.json")
    if FileManager.default.fileExists(atPath: candidate.path) {
      let data = try Data(contentsOf: candidate)
      return try JSONDecoder().decode(ShellFixtureJSON.self, from: data)
    }
    directory.deleteLastPathComponent()
  }
  Issue.record("TestFixtures/shell/shell-fixtures.json not found above #filePath")
  return ShellFixtureJSON(
    version: -1,
    launch: ShellFixtureJSON.Launch(
      canonicalArgument: "", aliasArgument: "", environmentKey: "", environmentValue: ""
    ),
    accessibilityIdentifiers: ShellFixtureJSON.Identifiers(
      tabs: [:], screens: [:], statusBanner: "", statusDismiss: "", statusRetry: "",
      placeholderRoot: "", placeholderTitle: "", placeholderTestMode: ""
    ),
    statusMessages: []
  )
}
