import SwiftUI
import VocalisContracts
import VocalisPersistence
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted tests for the composition root in `AppComposition`.
@MainActor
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

  func testDefaultLiveEnvironmentWiresPersistentRepositories() {
    let environment = AppComposition.makeEnvironment(options: LaunchOptions(runMode: .live))
    XCTAssertFalse(environment.services.isEmpty)
    XCTAssertTrue(environment.wiresOnlyAllowedServices)
    XCTAssertEqual(
      environment.services.map(typeName(of:)),
      [
        "Vocalis.PlaceholderAppService",
        "VocalisPersistence.SwiftDataRepository",
        "VocalisPersistence.SwiftDataRepository",
        "VocalisPersistence.SwiftDataRepository",
        "VocalisTTS.SystemTTSService",
        "VocalisTTS.SystemVoiceCatalog",
        "VocalisPersistence.HistoryRecorder",
        "VocalisAI.OnDeviceExpansionService",
        "VocalisAI.RuleBasedGuardrailPolicy",
        "VocalisPersistence.SwiftDataRepository",
        "VocalisPersistence.SeedUrgentPhraseProvider",
        "VocalisPersistence.SwiftDataRepository",
        "VocalisSpeech.SpeechInputController",
        "VocalisAI.OnDeviceConversationReader",
        "VocalisAI.OnDeviceFaithfulnessJudge",
      ])
    XCTAssertTrue(environment.phraseRepository is SwiftDataRepository)
    XCTAssertTrue(environment.historyRepository is SwiftDataRepository)
    XCTAssertTrue(environment.settingsRepository is SwiftDataRepository)
    XCTAssertEqual(
      environment.services.map(\.origin),
      [.fake] + Array(repeating: .live, count: 14))
  }

  func testLiveRepositoriesReadTheSharedStore() async throws {
    let environment = LiveComposition.makeEnvironment()
    let phraseRepository = try XCTUnwrap(environment.phraseRepository)
    let historyRepository = try XCTUnwrap(environment.historyRepository)
    let settingsRepository = try XCTUnwrap(environment.settingsRepository)

    _ = try await settingsRepository.settings()
    _ = try await phraseRepository.allPhrases()
    _ = try await historyRepository.allHistoryEntries()
  }

  /// The live app must save what the user says: typed and suggested
  /// sentences go through the same store history reads from.
  func testLiveCandidateSavingWritesToTheSharedHistory() async throws {
    let environment = LiveComposition.makeEnvironment()
    let candidateSaving = try XCTUnwrap(environment.candidateSaving)
    let historyRepository = try XCTUnwrap(environment.historyRepository)
    XCTAssertTrue(candidateSaving is SwiftDataRepository)

    let result = try await candidateSaving.recordInHistory(
      CandidateSelection(
        candidate: Candidate(text: "Live save check", isUserAuthored: true),
        inputText: "Live save check",
        language: .english,
        spokenAt: Date()
      ))
    let entry = try XCTUnwrap(result.entry)
    let stored = try await historyRepository.allHistoryEntries()
    XCTAssertTrue(stored.contains { $0.id == entry.id })
    try await historyRepository.deleteHistoryEntry(id: entry.id)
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
      [
        "VocalisTestSupport.FakeAppService",
        "VocalisTestSupport.FakePhraseRepository",
        "VocalisTestSupport.FakeHistoryRepository",
        "VocalisTestSupport.FakeSettingsRepository",
        "VocalisTestSupport.FakeTTSService",
        "VocalisTestSupport.FakeTTSVoiceCatalog",
        "VocalisTestSupport.FakeHistoryRecording",
        "VocalisTestSupport.FakeExpansionService",
        "VocalisTestSupport.FakeGuardrailPolicy",
        "VocalisTestSupport.FakeCandidateSaving",
        "VocalisTestSupport.FakeProfileRepository",
        "VocalisTestSupport.FakeContextPresetRepository",
        "VocalisTestSupport.FakeVocabularyRepository",
        "VocalisTestSupport.FakePersonalizationFeedbackStore",
        "VocalisTestSupport.FakeUrgentPhraseProvider",
        "VocalisTestSupport.FakeOnboardingStateStore",
        "VocalisTestSupport.FakeHistoryRepository",
        "VocalisTestSupport.FakeSpeechInput",
        "VocalisTestSupport.FakeConversationReader",
      ])
    XCTAssertTrue(environment.phraseRepository is VocalisTestSupport.FakePhraseRepository)
    XCTAssertTrue(environment.historyRepository is VocalisTestSupport.FakeHistoryRepository)
    XCTAssertTrue(environment.settingsRepository is VocalisTestSupport.FakeSettingsRepository)
  }

  func testQuickAndLiveAreOfferedOnlyWithBothChecksAvailable() {
    func modes(judge: ScriptedFaithfulnessJudge?, rules: Bool) -> Set<ConversationMode> {
      AppSession.availableModes(
        for: AppEnvironment(
          runMode: .test, guardrailPolicy: rules ? FakeGuardrailPolicy() : nil,
          faithfulnessJudge: judge))
    }
    XCTAssertEqual(
      modes(judge: ScriptedFaithfulnessJudge(), rules: true), [.choose, .quick, .live])
    XCTAssertEqual(
      modes(judge: ScriptedFaithfulnessJudge(isAvailable: false), rules: true), [.choose])
    XCTAssertEqual(modes(judge: ScriptedFaithfulnessJudge(), rules: false), [.choose])
    XCTAssertEqual(modes(judge: nil, rules: true), [.choose])
  }

  /// D32: what a Release build passes, with both checks available.
  func testBuildWithoutAutoSpeakOffersOnlyChoose() {
    let environment = AppEnvironment(
      runMode: .test, guardrailPolicy: FakeGuardrailPolicy(),
      faithfulnessJudge: ScriptedFaithfulnessJudge())
    XCTAssertEqual(
      AppSession.availableModes(for: environment, offersAutoSpeak: false), [.choose])
  }

  func testTestCompositionHasNoJudgeUnlessTheLaunchScriptsOne() {
    XCTAssertNil(TestComposition.makeEnvironment().faithfulnessJudge)
    let scripted = UITestJudgeConfiguration(environment: [UITestJudgeConfiguration.key: "faithful"])
    XCTAssertEqual(scripted.verdicts, [.faithful])
    XCTAssertTrue(scripted.makeJudge()?.isAvailable == true)
    let unavailable = UITestJudgeConfiguration(
      environment: [UITestJudgeConfiguration.key: UITestJudgeConfiguration.unavailableValue])
    XCTAssertTrue(unavailable.makeJudge()?.isAvailable == false)
  }

  func testLiveCompositionWiresTheOnDeviceJudgeAndRules() {
    let environment = LiveComposition.makeEnvironment()
    XCTAssertNotNil(environment.faithfulnessJudge)
    XCTAssertNotNil(environment.guardrailPolicy)
    XCTAssertEqual(environment.faithfulnessJudge?.origin, .live)
  }

  func testTestCompositionSharesSettingsWithHistoryFake() async throws {
    let environment = TestComposition.makeEnvironment()
    let historyRepository = try XCTUnwrap(environment.historyRepository)
    let settingsRepository = try XCTUnwrap(environment.settingsRepository)

    _ = try await settingsRepository.setHistoryEnabled(false)
    let result = try await historyRepository.appendHistoryEntry(
      HistoryDraft(text: "Hello there", language: .english, source: .text))
    XCTAssertEqual(result, .historyDisabled)
    let entries = try await historyRepository.allHistoryEntries()
    XCTAssertEqual(entries, [])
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

  func testAuditFailsClosedOnLiveRepositoryInTestMode() {
    let unsafe = AppEnvironment(runMode: .test, phraseRepository: LivePhraseRepositoryStub())
    XCTAssertFalse(unsafe.wiresOnlyAllowedServices)

    let audited = AppComposition.audited(unsafe)
    XCTAssertTrue(audited.isTestMode)
    XCTAssertTrue(audited.services.isEmpty)
    XCTAssertNil(audited.phraseRepository)
    XCTAssertNil(audited.historyRepository)
    XCTAssertNil(audited.settingsRepository)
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

/// Stands in for a real phrase store; only the audit tests use it.
private struct LivePhraseRepositoryStub: PhraseRepository {
  var origin: ServiceOrigin { .live }

  func phrases(matching filter: PhraseFilter) async throws(RepositoryError) -> [PhraseItem] {
    throw .storageFailure
  }

  func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem {
    throw .storageFailure
  }

  func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }

  func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }

  func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion {
    throw .storageFailure
  }

  func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError)
    -> PhraseItem
  {
    throw .storageFailure
  }
}
