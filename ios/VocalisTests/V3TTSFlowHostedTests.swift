import Foundation
import VocalisContracts
import VocalisPersistence
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted integration tests for the V3 phrase-speak flow over the real
/// persisted store, plus no-models and settings persistence checks (V3-T11).
///
/// These run inside the app host on the iPad simulator. Phrase speaking uses
/// the deterministic `VocalisTestSupport` fakes; history, settings and phrases
/// use the real `SwiftDataRepository` in a temporary file store so relaunch
/// persistence is asserted end to end.
final class V3TTSFlowHostedTests: XCTestCase {
  // MARK: - Helpers

  private func makeStoreDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appending(
      path: "VocalisV3Hosted-\(UUID().uuidString)",
      directoryHint: .isDirectory
    )
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
  }

  private func removeStoreDirectory(_ directory: URL) {
    try? FileManager.default.removeItem(at: directory)
  }

  private func storeDirectoryBytes(at directory: URL) throws -> Data {
    guard
      let enumerator = FileManager.default.enumerator(
        at: directory,
        includingPropertiesForKeys: [.isRegularFileKey]
      )
    else {
      return Data()
    }
    var bytes = Data()
    for case let fileURL as URL in enumerator {
      let isRegularFile = try fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile
      guard isRegularFile == true else {
        continue
      }
      bytes.append(try Data(contentsOf: fileURL))
    }
    return bytes
  }

  private func containsUTF8(_ text: String, in data: Data) -> Bool {
    data.range(of: Data(text.utf8)) != nil
  }

  private func makeHarness(
    service: FakeTTSService,
    catalog: FakeTTSVoiceCatalog,
    repository: SwiftDataRepository
  ) -> V3TTSFlowHarness {
    V3TTSFlowHarness(
      ttsService: service,
      voiceCatalog: catalog,
      historyRecording: HistoryRecorder(repository: repository),
      now: { LocalDataFixtures.referenceDate }
    )
  }

  // MARK: - Phrase speak + history integration

  func testPhraseSpeakRecordsHistoryAndSurvivesRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = directory.appending(path: LocalDataFiles.storeFileName)

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = SwiftDataRepository(container: firstContainer, primaryLanguage: .english)
    let service = FakeTTSService()
    let catalog = TTSFixtures.makeAllVoicesCatalog()
    let harness = makeHarness(service: service, catalog: catalog, repository: firstRepository)
    let firstTime = LocalDataFixtures.referenceDate
    let secondTime = firstTime.addingTimeInterval(30)

    let englishOutcome = await harness.speak(
      phrase: LocalDataFixtures.starterPhrases[0],
      spokenAt: firstTime
    )
    let portugueseOutcome = await harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: secondTime
    )

    XCTAssertEqual(englishOutcome, .completed)
    XCTAssertEqual(portugueseOutcome, .completed)
    let displayedText = await harness.displayedText
    let displayedLanguage = await harness.displayedLanguage
    let speakingState = await harness.speakingState
    XCTAssertEqual(displayedText, TTSFixtures.portuguesePhrase)
    XCTAssertEqual(displayedLanguage, .brazilianPortuguese)
    XCTAssertEqual(speakingState, .idle)

    // Replay and stop never duplicate history entries. The fake records the
    // two speaks, the replay and the stop in order.
    let replayOutcome = await harness.replay()
    XCTAssertEqual(replayOutcome, .completed)
    await harness.stop()
    let events = await service.events
    XCTAssertEqual(events.count, 4)
    XCTAssertEqual(events.last, .stop)

    let firstEntries = try await firstRepository.allHistoryEntries()
    XCTAssertEqual(
      firstEntries.map(\.text),
      [
        TTSFixtures.portuguesePhrase,
        LocalDataFixtures.starterPhrases[0].text,
      ])
    XCTAssertEqual(firstEntries.map(\.language), [.brazilianPortuguese, .english])
    XCTAssertEqual(firstEntries.map(\.source), [.phraseBank, .phraseBank])
    XCTAssertEqual(firstEntries.map(\.createdAt), [secondTime, firstTime])

    // Relaunch: a fresh container over the same file sees the same history.
    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = SwiftDataRepository(
      container: secondContainer, primaryLanguage: .english)
    let relaunchedEntries = try await secondRepository.allHistoryEntries()
    XCTAssertEqual(relaunchedEntries, firstEntries)

    let relaunchedService = FakeTTSService()
    let relaunchedHarness = makeHarness(
      service: relaunchedService,
      catalog: catalog,
      repository: secondRepository
    )
    let newOutcome = await relaunchedHarness.speakPhrase(
      text: "Boa noite.",
      language: .brazilianPortuguese,
      spokenAt: secondTime.addingTimeInterval(30)
    )
    XCTAssertEqual(newOutcome, .completed)
    let afterRelaunchSpeak = try await secondRepository.allHistoryEntries()
    XCTAssertEqual(afterRelaunchSpeak.count, 3)
    XCTAssertEqual(afterRelaunchSpeak.first?.text, "Boa noite.")
  }

  func testHistoryCRUDSaveAsPhraseUndoAndClearSurviveRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = directory.appending(path: LocalDataFiles.storeFileName)

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = SwiftDataRepository(container: firstContainer, primaryLanguage: .english)
    let service = FakeTTSService()
    let catalog = TTSFixtures.makeAllVoicesCatalog()
    let harness = makeHarness(service: service, catalog: catalog, repository: firstRepository)
    let base = LocalDataFixtures.referenceDate
    let waterPhrase = LocalDataFixtures.starterPhrases[3]

    let firstOutcome = await harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: base
    )
    let secondOutcome = await harness.speakPhrase(
      text: waterPhrase.text,
      language: .brazilianPortuguese,
      spokenAt: base.addingTimeInterval(10)
    )
    XCTAssertEqual(firstOutcome, .completed)
    XCTAssertEqual(secondOutcome, .completed)

    let entries = try await firstRepository.allHistoryEntries()
    XCTAssertEqual(entries.count, 2)
    let waterMatches = try await firstRepository.searchHistory("agua")
    XCTAssertEqual(waterMatches.map(\.text), [waterPhrase.text])
    let helloMatches = try await firstRepository.searchHistory("HELLO")
    XCTAssertEqual(helloMatches.map(\.text), [TTSFixtures.englishPhrase])

    // Save a history utterance as a phrase, then delete and undo it.
    let savedEntry = try XCTUnwrap(entries.first { $0.text == TTSFixtures.englishPhrase })
    let savedPhrase = try await firstRepository.savePhrase(from: savedEntry)
    XCTAssertEqual(savedPhrase.text, savedEntry.text)
    XCTAssertEqual(savedPhrase.language, savedEntry.language)
    XCTAssertEqual(savedPhrase.source, .savedFromUtterance)
    XCTAssertFalse(savedPhrase.isFavorite)
    let phrasesAfterSave = try await firstRepository.allPhrases()
    XCTAssertEqual(phrasesAfterSave, [savedPhrase])

    let deletion = try await firstRepository.deletePhrase(id: savedPhrase.id)
    let phrasesAfterDelete = try await firstRepository.allPhrases()
    XCTAssertTrue(phrasesAfterDelete.isEmpty)
    let restored = try await firstRepository.undoPhraseDeletion(deletion)
    XCTAssertEqual(restored, savedPhrase)
    let phrasesAfterUndo = try await firstRepository.allPhrases()
    XCTAssertEqual(phrasesAfterUndo, [savedPhrase])

    // Delete one history entry (the other stays), then relaunch.
    try await firstRepository.deleteHistoryEntry(id: savedEntry.id)
    let remaining = try await firstRepository.allHistoryEntries()
    XCTAssertEqual(remaining.count, 1)
    XCTAssertEqual(remaining.first?.text, waterPhrase.text)

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = SwiftDataRepository(
      container: secondContainer, primaryLanguage: .english)
    let relaunchedEntries = try await secondRepository.allHistoryEntries()
    XCTAssertEqual(relaunchedEntries, remaining)
    let relaunchedPhrases = try await secondRepository.allPhrases()
    XCTAssertEqual(relaunchedPhrases, [savedPhrase])
    let helloAfterDelete = try await secondRepository.searchHistory("hello")
    XCTAssertTrue(helloAfterDelete.isEmpty)

    // Clear all persists across another relaunch.
    try await secondRepository.clearHistory()
    let thirdContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let thirdRepository = SwiftDataRepository(container: thirdContainer, primaryLanguage: .english)
    let clearedEntries = try await thirdRepository.allHistoryEntries()
    XCTAssertTrue(clearedEntries.isEmpty)
    let phrasesAfterClear = try await thirdRepository.allPhrases()
    XCTAssertEqual(phrasesAfterClear, [savedPhrase])
  }

  func testHistoryDisabledSpeaksWhileStoringNoTextAndPersistsOffAcrossRelaunch() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = directory.appending(path: LocalDataFiles.storeFileName)
    let keptText = TTSFixtures.englishPhrase
    let refusedText = "Texto que não deve ser armazenado."

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = SwiftDataRepository(container: firstContainer, primaryLanguage: .english)
    let kept = try await firstRepository.appendHistoryEntry(
      HistoryDraft(text: keptText, language: .english, source: .phraseBank))
    XCTAssertNotNil(kept.entry)
    _ = try await firstRepository.setHistoryEnabled(false)

    let service = FakeTTSService()
    let harness = makeHarness(
      service: service,
      catalog: TTSFixtures.makeAllVoicesCatalog(),
      repository: firstRepository
    )
    let outcome = await harness.speakPhrase(
      text: refusedText,
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate
    )

    XCTAssertEqual(outcome, .completed)
    let lastHistoryResult = await harness.lastHistoryResult
    let displayedText = await harness.displayedText
    let eventCount = await service.events.count
    XCTAssertEqual(lastHistoryResult, .historyDisabled)
    XCTAssertEqual(displayedText, refusedText)
    XCTAssertEqual(eventCount, 1)
    let entries = try await firstRepository.allHistoryEntries()
    XCTAssertEqual(entries.map(\.text), [keptText])

    let bytes = try storeDirectoryBytes(at: directory)
    XCTAssertTrue(containsUTF8(keptText, in: bytes), "positive control: kept text is in the store")
    XCTAssertFalse(containsUTF8(refusedText, in: bytes))

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = SwiftDataRepository(
      container: secondContainer, primaryLanguage: .english)
    let settingsAfterRelaunch = try await secondRepository.settings()
    XCTAssertFalse(settingsAfterRelaunch.isHistoryEnabled)
    let relaunchedTexts = try await secondRepository.allHistoryEntries().map(\.text)
    XCTAssertEqual(relaunchedTexts, [keptText])

    _ = try await secondRepository.setHistoryEnabled(true)
    let relaunchedHarness = makeHarness(
      service: FakeTTSService(),
      catalog: TTSFixtures.makeAllVoicesCatalog(),
      repository: secondRepository
    )
    let freshOutcome = await relaunchedHarness.speakPhrase(
      text: "Fresh start",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(20)
    )
    XCTAssertEqual(freshOutcome, .completed)
    let finalTexts = try await secondRepository.allHistoryEntries().map(\.text)
    XCTAssertEqual(finalTexts, ["Fresh start", keptText])
  }

  // MARK: - Error fallback, retry, pt-BR fallback

  func testTTSErrorFallbackKeepsTextRecordsOnceAndRetryReplays() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = directory.appending(path: LocalDataFiles.storeFileName)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let repository = SwiftDataRepository(container: container, primaryLanguage: .english)
    let service = FakeTTSService()
    await service.enqueueSpeakFailure(.synthesisFailed)
    let harness = makeHarness(
      service: service,
      catalog: TTSFixtures.makeAllVoicesCatalog(),
      repository: repository
    )

    let failed = await harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )
    XCTAssertEqual(failed, .failed(.synthesisFailed))
    let failedState = await harness.speakingState
    let failedText = await harness.displayedText
    let canReplay = await harness.canReplay
    XCTAssertEqual(failedState, .failed(.synthesisFailed))
    XCTAssertEqual(failedText, TTSFixtures.englishPhrase)
    XCTAssertTrue(canReplay)
    let entriesAfterFailure = try await repository.allHistoryEntries()
    XCTAssertEqual(entriesAfterFailure.count, 1)

    let retried = await harness.retry()
    XCTAssertEqual(retried, .completed)
    let retriedState = await harness.speakingState
    XCTAssertEqual(retriedState, .idle)
    let entriesAfterRetry = try await repository.allHistoryEntries()
    XCTAssertEqual(entriesAfterRetry.count, 1)
    let events = await service.events
    XCTAssertEqual(events.count, 2)
    XCTAssertEqual(events.last, .replay(TTSFixtures.englishUtterance))

    // No installed voice: visible text stays, no TTS or history write.
    let silentService = FakeTTSService()
    let silentHarness = makeHarness(
      service: silentService,
      catalog: TTSFixtures.makeEmptyCatalog(),
      repository: repository
    )
    let missing = await silentHarness.speakPhrase(
      text: "Sem voz.",
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(60)
    )
    XCTAssertEqual(missing, .failed(.voiceUnavailable))
    let silentText = await silentHarness.displayedText
    let silentEvents = await silentService.events
    XCTAssertEqual(silentText, "Sem voz.")
    XCTAssertTrue(silentEvents.isEmpty)
    let entriesAfterMissingVoice = try await repository.allHistoryEntries()
    XCTAssertEqual(entriesAfterMissingVoice.count, 1)
  }

  func testMissingPortugueseVoiceUsesEnglishFallbackAndKeepsLanguage() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = SwiftDataRepository(container: container, primaryLanguage: .english)
    let service = FakeTTSService()
    let harness = makeHarness(
      service: service,
      catalog: TTSFixtures.makeMissingPortugueseCatalog(),
      repository: repository
    )

    let outcome = await harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate
    )

    XCTAssertEqual(outcome, .completed)
    let availability = await harness.lastVoiceAvailability
    XCTAssertEqual(
      availability,
      .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishPremium)
    )
    let utterance = await service.lastUtterance
    XCTAssertEqual(utterance?.text, TTSFixtures.portuguesePhrase)
    XCTAssertEqual(utterance?.language, .brazilianPortuguese)
    XCTAssertEqual(utterance?.voice, TTSFixtures.englishPremium)
    let entries = try await repository.allHistoryEntries()
    XCTAssertEqual(entries.count, 1)
    XCTAssertEqual(entries.first?.language, .brazilianPortuguese)
    XCTAssertEqual(entries.first?.source, .phraseBank)
  }

  // MARK: - Settings persistence

  func testSettingsPersistenceAcrossRelaunchForExistingContractFields() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = directory.appending(path: LocalDataFiles.storeFileName)
    let profile = ProfileBasics(
      displayName: "Vocalis Tester", primaryLanguage: .brazilianPortuguese)

    let firstContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let firstRepository = SwiftDataRepository(container: firstContainer, primaryLanguage: .english)
    let defaults = try await firstRepository.settings()
    XCTAssertTrue(defaults.isHistoryEnabled)
    XCTAssertEqual(defaults.profile.primaryLanguage, .english)

    let saved = try await firstRepository.setProfileBasics(profile)
    XCTAssertEqual(saved.profile, profile)
    _ = try await firstRepository.setHistoryEnabled(false)

    let secondContainer = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let secondRepository = SwiftDataRepository(
      container: secondContainer, primaryLanguage: .english)
    let reloaded = try await secondRepository.settings()
    XCTAssertEqual(reloaded.profile, profile)
    XCTAssertFalse(reloaded.isHistoryEnabled)
  }

  // MARK: - No-models-installed behavior

  func testAppBundleAndCompositionsContainNoModelOrSTTArtifacts() throws {
    let modelExtensions: Set<String> = [
      "mlmodel", "mlmodelc", "mlpackage", "onnx", "gguf", "safetensors", "tflite",
    ]
    var found: [String] = []
    if let resourceURL = Bundle.main.resourceURL {
      let enumerator = FileManager.default.enumerator(
        at: resourceURL,
        includingPropertiesForKeys: [.isRegularFileKey]
      )
      while let fileURL = enumerator?.nextObject() as? URL {
        if modelExtensions.contains(fileURL.pathExtension.lowercased()) {
          found.append(fileURL.path)
        }
      }
    }
    XCTAssertTrue(found.isEmpty, "Model artifacts found in app bundle: \(found)")

    // AI and speech services exist since V4 and V6 but must stay on device: they may only come
    // from the on-device modules, and no cloud or network service type may be wired at all.
    let onDeviceModules = ["VocalisAI.", "VocalisSpeech.", "VocalisTestSupport."]
    let aiTypeTokens = ["Model", "LLM", "Speech", "STT", "CoreML", "AI"]
    let forbiddenNetworkTokens = ["Cloud", "Remote", "Network", "HTTP", "URLSession", "Server"]
    for environment in [
      TestComposition.makeEnvironment(),
      MainActor.assumeIsolated { LiveComposition.makeEnvironment() },
    ] {
      XCTAssertTrue(environment.wiresOnlyAllowedServices)
      for service in environment.services {
        let name = String(reflecting: type(of: service))
        for token in forbiddenNetworkTokens {
          XCTAssertFalse(
            name.contains(token),
            "Network or cloud service \(name) in \(environment.runMode)"
          )
        }
        if aiTypeTokens.contains(where: { name.contains($0) }) {
          XCTAssertTrue(
            onDeviceModules.contains(where: { name.hasPrefix($0) }),
            "AI/model/STT service \(name) is not from an on-device module in \(environment.runMode)"
          )
        }
      }
    }
  }
}
