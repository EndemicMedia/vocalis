import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func expectTTSError<T>(
  _ expected: TTSError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as TTSError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

private struct TTSRunResult: Equatable {
  let events: [FakeTTSEvent]
  let stateHistory: [TTSSpeakingState]
  let lastUtterance: TTSUtterance?
  let errorCodes: [String]
  let pendingSpeakResponses: Int
  let pendingReplayResponses: Int
}

private func runScriptedTTSDeterminismScenario() async -> TTSRunResult {
  let service = FakeTTSService()
  await service.enqueueSpeakResponses([
    .success,
    .failure(.synthesisFailed),
    .failure(.audioUnavailable),
  ])
  await service.enqueueReplayResponses([
    .failure(.voiceUnavailable),
    .delayed(.zero),
  ])
  var errorCodes: [String] = []

  do {
    try await service.speak(TTSFixtures.englishUtterance)
  } catch {
    errorCodes.append(error.code)
  }
  do {
    try await service.speak(TTSFixtures.portugueseUtterance)
  } catch {
    errorCodes.append(error.code)
  }
  do {
    try await service.replay()
  } catch {
    errorCodes.append(error.code)
  }
  do {
    try await service.replay()
  } catch {
    errorCodes.append(error.code)
  }
  do {
    try await service.speak(TTSFixtures.englishSlowLowPitchUtterance)
  } catch {
    errorCodes.append(error.code)
  }
  await service.stop()
  do {
    try await service.replay()
  } catch {
    errorCodes.append(error.code)
  }

  return TTSRunResult(
    events: await service.events,
    stateHistory: await service.stateHistory,
    lastUtterance: await service.lastUtterance,
    errorCodes: errorCodes,
    pendingSpeakResponses: await service.pendingSpeakResponseCount,
    pendingReplayResponses: await service.pendingReplayResponseCount
  )
}

@Suite("FakeTTSService deterministic scripting (V3-T10)")
struct FakeTTSServiceScriptingTests {
  @Test func recordsSpeakReplayAndStopEventsInOrder() async throws {
    let service = FakeTTSService()

    try await service.speak(TTSFixtures.englishUtterance)
    try await service.replay()
    try await service.speak(TTSFixtures.portugueseUtterance)
    await service.stop()
    try await service.replay()

    #expect(
      await service.events == [
        .speak(TTSFixtures.englishUtterance),
        .replay(TTSFixtures.englishUtterance),
        .speak(TTSFixtures.portugueseUtterance),
        .stop,
        .replay(TTSFixtures.portugueseUtterance),
      ])
    #expect(await service.lastUtterance == TTSFixtures.portugueseUtterance)
    #expect(
      await service.stateHistory == [
        .idle, .speaking, .idle, .speaking, .idle, .speaking, .idle, .speaking, .idle,
      ])
  }

  @Test func scriptedSuccessFailureAndLatencyAreConsumedFIFO() async throws {
    let service = FakeTTSService(speechDuration: .zero)
    await service.enqueueSpeakResponses([
      .success,
      .failure(.synthesisFailed),
      .failure(.audioUnavailable),
      .delayed(.zero),
    ])
    await service.enqueueReplayResponses([
      .failure(.voiceUnavailable),
      .success,
    ])
    #expect(await service.pendingSpeakResponseCount == 4)
    #expect(await service.pendingReplayResponseCount == 2)

    try await service.speak(TTSFixtures.englishUtterance)
    #expect(await service.pendingSpeakResponseCount == 3)
    #expect(await service.speakingState == .idle)

    await expectTTSError(.synthesisFailed) {
      try await service.speak(TTSFixtures.portugueseUtterance)
    }
    #expect(await service.speakingState == .failed(.synthesisFailed))
    #expect(await service.lastUtterance == TTSFixtures.portugueseUtterance)
    #expect(await service.pendingSpeakResponseCount == 2)

    await expectTTSError(.voiceUnavailable) {
      try await service.replay()
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))
    #expect(await service.pendingReplayResponseCount == 1)

    try await service.replay()
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingReplayResponseCount == 0)

    await expectTTSError(.audioUnavailable) {
      try await service.speak(TTSFixtures.englishSlowLowPitchUtterance)
    }
    #expect(await service.speakingState == .failed(.audioUnavailable))
    #expect(await service.pendingSpeakResponseCount == 1)

    try await service.speak(TTSFixtures.portugueseFastHighPitchUtterance)
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingSpeakResponseCount == 0)

    // Queue drained: the next speak succeeds again.
    try await service.speak(TTSFixtures.englishUtterance)
    #expect(await service.speakingState == .idle)
    #expect(
      await service.events == [
        .speak(TTSFixtures.englishUtterance),
        .speak(TTSFixtures.portugueseUtterance),
        .replay(TTSFixtures.portugueseUtterance),
        .replay(TTSFixtures.portugueseUtterance),
        .speak(TTSFixtures.englishSlowLowPitchUtterance),
        .speak(TTSFixtures.portugueseFastHighPitchUtterance),
        .speak(TTSFixtures.englishUtterance),
      ])
  }

  @Test func legacyFailureQueuesShareFIFOOrderWithScriptedResponses() async throws {
    let service = FakeTTSService()
    await service.enqueueSpeakFailure(.synthesisFailed)
    await service.enqueueSpeakResponse(.failure(.audioUnavailable))
    await service.enqueueSpeakFailure(.voiceUnavailable)
    #expect(await service.pendingSpeakResponseCount == 3)

    await expectTTSError(.synthesisFailed) {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    await expectTTSError(.audioUnavailable) {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    await expectTTSError(.voiceUnavailable) {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    try await service.speak(TTSFixtures.englishUtterance)

    #expect(await service.speakingState == .idle)
    #expect(await service.events.count == 4)
    #expect(await service.pendingSpeakResponseCount == 0)
  }

  @Test func scriptedDelayedSpeakSuspendsUntilStopAndKeepsReplayTarget() async throws {
    let service = FakeTTSService()
    await service.enqueueSpeakResponse(.delayed(.seconds(60)))
    let utterance = TTSFixtures.portugueseUtterance
    let call = Task {
      try await service.speak(utterance)
    }

    await service.waitUntilSpeaking()
    #expect(await service.speakingState == .speaking)
    #expect(await service.events == [.speak(utterance)])
    #expect(await service.pendingSpeakResponseCount == 0)
    #expect(await service.speechDuration == .zero)

    await service.stop()
    try await call.value

    #expect(await service.speakingState == .idle)
    #expect(await service.events == [.speak(utterance), .stop])
    #expect(await service.stateHistory == [.idle, .speaking, .idle])
    #expect(await service.lastUtterance == utterance)
  }

  @Test func scriptedDelayedSpeakEndsNormallyOnCallerCancellation() async throws {
    let service = FakeTTSService()
    await service.enqueueSpeakResponse(.delayed(.seconds(60)))
    let utterance = TTSFixtures.englishSlowLowPitchUtterance
    let call = Task {
      try await service.speak(utterance)
    }

    await service.waitUntilSpeaking()
    call.cancel()
    try await call.value

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle, .speaking, .idle])
    #expect(await service.events == [.speak(utterance)])
  }

  @Test func invalidUtteranceDoesNotConsumeScriptedResponse() async throws {
    let service = FakeTTSService()
    await service.enqueueSpeakFailure(.synthesisFailed)

    await expectTTSError(.emptyText) {
      try await service.speak(TTSUtterance(text: "  ", language: .english))
    }
    #expect(await service.events.isEmpty)
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingSpeakResponseCount == 1)

    await expectTTSError(.synthesisFailed) {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    #expect(await service.pendingSpeakResponseCount == 0)
    #expect(await service.events == [.speak(TTSFixtures.englishUtterance)])
  }

  @Test func supersedingSpeakCancelsDelayedScriptWithoutStaleIdle() async throws {
    let service = FakeTTSService()
    await service.enqueueSpeakResponses([
      .delayed(.seconds(60)),
      .delayed(.seconds(60)),
    ])
    let first = TTSFixtures.englishUtterance
    let second = TTSFixtures.portugueseUtterance
    let firstCall = Task {
      try await service.speak(first)
    }

    await service.waitUntilSpeaking()
    let secondCall = Task {
      try await service.speak(second)
    }
    try await firstCall.value

    #expect(await service.speakingState == .speaking)
    #expect(await service.lastUtterance == second)
    #expect(
      await service.events == [.speak(first), .speak(second)])

    await service.stop()
    try await secondCall.value

    #expect(await service.speakingState == .idle)
    #expect(
      await service.events == [.speak(first), .speak(second), .stop])
  }

  @Test func replayFailureKeepsLastUtteranceAndIsOneShot() async throws {
    let service = FakeTTSService()
    await service.enqueueReplayFailure(.voiceUnavailable)
    await service.enqueueReplayResponse(.success)
    let utterance = TTSFixtures.portugueseUtterance
    try await service.speak(utterance)

    await expectTTSError(.voiceUnavailable) {
      try await service.replay()
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))
    #expect(await service.lastUtterance == utterance)
    #expect(await service.pendingReplayResponseCount == 1)

    try await service.replay()
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingReplayResponseCount == 0)
    #expect(
      await service.events == [
        .speak(utterance), .replay(utterance), .replay(utterance),
      ])
  }

  @Test func scriptedScenarioIsDeterministicAcrossRunsAndInstances() async {
    let first = await runScriptedTTSDeterminismScenario()
    let second = await runScriptedTTSDeterminismScenario()

    #expect(first == second)
    #expect(first.errorCodes == ["synthesis-failed", "voice-unavailable", "audio-unavailable"])
    #expect(first.events.count == 7)
    #expect(first.lastUtterance == TTSFixtures.englishSlowLowPitchUtterance)
    #expect(first.pendingSpeakResponses == 0)
    #expect(first.pendingReplayResponses == 0)
    #expect(
      first.stateHistory == [
        .idle,
        .speaking,
        .idle,
        .failed(.synthesisFailed),
        .failed(.voiceUnavailable),
        .speaking,
        .idle,
        .failed(.audioUnavailable),
        .idle,
        .speaking,
        .idle,
      ])
  }

  @Test func resetClearsScriptedResponsesAndObservations() async throws {
    let service = FakeTTSService(speechDuration: .seconds(30))
    await service.enqueueSpeakResponse(.delayed(.seconds(60)))
    await service.enqueueReplayFailure(.voiceUnavailable)
    await service.enqueueReplayResponse(.success)
    let call = Task {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    await service.waitUntilSpeaking()

    await service.reset()
    try await call.value

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle])
    #expect(await service.events.isEmpty)
    #expect(await service.lastUtterance == nil)
    #expect(await service.speechDuration == .zero)
    #expect(await service.pendingSpeakResponseCount == 0)
    #expect(await service.pendingReplayResponseCount == 0)
    await expectTTSError(.nothingToReplay) {
      try await service.replay()
    }
  }
}

@Suite("TTS fixtures and voice availability (V3-T10)")
struct TTSFixturesTests {
  @Test func allVoicesMatchCatalogOrderingAndCoverBothLanguages() async {
    let voices = await TTSFixtures.makeAllVoicesCatalog().availableVoices()
    #expect(voices == TTSFixtures.allVoices)
    #expect(voices.count == 5)
    #expect(Set(voices.map(\.identifier)).count == voices.count)
    #expect(Set(voices.map(\.language)) == Set(LanguageTag.mvpLanguages))
    #expect(TTSFixtures.defaultEnglishVoice == TTSFixtures.englishPremium)
    #expect(TTSFixtures.defaultPortugueseVoice == TTSFixtures.portuguesePremium)
  }

  @Test func installedPtBRVoiceIsAvailableAndHonorsPreferredVoice() async {
    let catalog = TTSFixtures.makeAllVoicesCatalog()
    let best = await catalog.availability(for: .brazilianPortuguese)
    #expect(best == .available(voice: TTSFixtures.portuguesePremium))
    #expect(best.isAvailable)
    #expect(best.fallbackVoice == nil)
    #expect(best.voice == TTSFixtures.portuguesePremium)

    let preferred = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: TTSFixtures.portugueseStandard.identifier
    )
    #expect(preferred == .available(voice: TTSFixtures.portugueseStandard))

    let english = await catalog.availability(for: .english)
    #expect(english == .available(voice: TTSFixtures.englishPremium))
  }

  @Test func missingPortugueseVoiceReportsFallbackAndTypedSpeakFailure() async {
    let catalog = TTSFixtures.makeMissingPortugueseCatalog()
    let availability = await catalog.availability(for: .brazilianPortuguese)
    #expect(
      availability
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishPremium))
    #expect(!availability.isAvailable)
    #expect(availability.voice == TTSFixtures.englishPremium)
    #expect(availability.fallbackVoice == TTSFixtures.englishPremium)

    let preferred = await catalog.availability(
      for: .brazilianPortuguese,
      preferredIdentifier: TTSFixtures.englishStandard.identifier
    )
    #expect(
      preferred
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishStandard))

    let service = FakeTTSService()
    await service.enqueueSpeakFailure(.voiceUnavailable)
    await expectTTSError(.voiceUnavailable) {
      try await service.speak(TTSFixtures.portugueseUtterance)
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))
    #expect(await service.lastUtterance == TTSFixtures.portugueseUtterance)
  }

  @Test func missingEnglishAndEmptyCatalogsReportTypedAvailability() async {
    let missingEnglish = TTSFixtures.makeMissingEnglishCatalog()
    let english = await missingEnglish.availability(for: .english)
    #expect(
      english
        == .unavailable(language: .english, fallback: TTSFixtures.portuguesePremium))
    #expect(
      await missingEnglish.availability(for: .brazilianPortuguese)
        == .available(voice: TTSFixtures.portuguesePremium))

    let empty = TTSFixtures.makeEmptyCatalog()
    let none = await empty.availability(for: .brazilianPortuguese)
    #expect(none == .unavailable(language: .brazilianPortuguese, fallback: nil))
    #expect(none.voice == nil)
    #expect(none.fallbackVoice == nil)
  }

  @Test func utteranceFixturesCoverLanguagesRateAndPitchAndValidate() throws {
    let utterances = TTSFixtures.allUtterances
    #expect(utterances.count == 4)
    #expect(
      utterances.map(\.language) == [
        .english, .brazilianPortuguese, .english, .brazilianPortuguese,
      ])
    for utterance in utterances {
      try utterance.validate()
    }
    #expect(TTSFixtures.englishUtterance.rate == TTSUtterance.normalRate)
    #expect(TTSFixtures.englishUtterance.pitch == TTSUtterance.normalPitch)
    #expect(TTSFixtures.portugueseUtterance.rate == TTSUtterance.normalRate)
    #expect(TTSFixtures.portugueseUtterance.pitch == TTSUtterance.normalPitch)
    #expect(TTSFixtures.englishSlowLowPitchUtterance.rate == TTSFixtures.slowRate)
    #expect(TTSFixtures.englishSlowLowPitchUtterance.pitch == TTSFixtures.lowPitch)
    #expect(TTSFixtures.portugueseFastHighPitchUtterance.rate == TTSFixtures.fastRate)
    #expect(TTSFixtures.portugueseFastHighPitchUtterance.pitch == TTSFixtures.highPitch)
    #expect(TTSFixtures.englishUtterance.voice == TTSFixtures.englishPremium)
    #expect(TTSFixtures.portugueseUtterance.voice == TTSFixtures.portuguesePremium)
  }

  @Test func phraseSpeakHistoryDraftsUsePhraseBankSourceAndDeterministicTimes() throws {
    let drafts = TTSFixtures.phraseSpeakHistoryDrafts
    #expect(drafts.count == 2)
    #expect(drafts.map(\.source) == [.phraseBank, .phraseBank])
    #expect(drafts.map(\.text) == [TTSFixtures.englishPhrase, TTSFixtures.portuguesePhrase])
    #expect(
      drafts.map(\.spokenAt)
        == [
          LocalDataFixtures.referenceDate,
          LocalDataFixtures.referenceDate.addingTimeInterval(1),
        ])
    for draft in drafts {
      try draft.validate()
    }
    let seedTexts = Set(LocalDataFixtures.seedPhraseSpecs.map(\.text))
    #expect(seedTexts.contains(TTSFixtures.englishPhrase))
    #expect(seedTexts.contains(TTSFixtures.portuguesePhrase))
  }

  @Test func jsonFixtureMirrorsSwiftFixtures() async throws {
    let fixture = try loadTTSFixtureJSON()
    #expect(fixture.version == 1)
    #expect(fixture.voices.count == 5)

    let swiftVoices: [(String, TTSVoice)] = [
      ("englishPremium", TTSFixtures.englishPremium),
      ("englishEnhanced", TTSFixtures.englishEnhanced),
      ("englishStandard", TTSFixtures.englishStandard),
      ("portuguesePremium", TTSFixtures.portuguesePremium),
      ("portugueseStandard", TTSFixtures.portugueseStandard),
    ]
    for (key, voice) in swiftVoices {
      let dto = try #require(fixture.voices[key])
      #expect(dto.identifier == voice.identifier)
      #expect(dto.name == voice.name)
      #expect(dto.language == voice.language.rawValue)
      #expect(dto.quality == TTSFixtureJSON.qualityName(voice.quality))
    }

    let voiceSets: [(String, [TTSVoice])] = [
      ("all", TTSFixtures.allVoices),
      ("englishOnly", TTSFixtures.englishOnlyVoices),
      ("portugueseOnly", TTSFixtures.portugueseOnlyVoices),
      ("empty", TTSFixtures.emptyVoices),
    ]
    for (setName, voices) in voiceSets {
      let keys = try #require(fixture.voiceSets[setName])
      #expect(keys.count == voices.count)
      for (key, voice) in zip(keys, voices) {
        #expect(try #require(fixture.voices[key]).identifier == voice.identifier)
      }
    }

    let utteranceFixtures: [(String, TTSUtterance)] = [
      ("english", TTSFixtures.englishUtterance),
      ("portuguese", TTSFixtures.portugueseUtterance),
      ("englishSlowLowPitch", TTSFixtures.englishSlowLowPitchUtterance),
      ("portugueseFastHighPitch", TTSFixtures.portugueseFastHighPitchUtterance),
    ]
    for (key, utterance) in utteranceFixtures {
      let dto = try #require(fixture.utterances[key])
      #expect(dto.text == utterance.text)
      #expect(dto.language == utterance.language.rawValue)
      #expect(dto.rate == utterance.rate)
      #expect(dto.pitch == utterance.pitch)
      let voiceKey = try #require(dto.voice)
      let voiceDTO = try #require(fixture.voices[voiceKey])
      #expect(voiceDTO.identifier == utterance.voice?.identifier)
    }

    for expectation in fixture.availability {
      let catalog = ttsCatalog(named: expectation.catalog)
      let language = try #require(LanguageTag(rawValue: expectation.language))
      let result = await catalog.availability(
        for: language,
        preferredIdentifier: expectation.preferredIdentifier
      )
      let expectedVoice = try expectation.voice.map { key in
        try #require(fixture.voices[key]).identifier
      }
      let expectedFallback = try expectation.fallback.map { key in
        try #require(fixture.voices[key]).identifier
      }
      switch expectation.kind {
      case "available":
        #expect(result.isAvailable)
        #expect(result.voice?.identifier == expectedVoice)
        #expect(result.fallbackVoice == nil)
      case "unavailable":
        #expect(!result.isAvailable)
        #expect(result.language == language)
        #expect(result.voice?.identifier == expectedVoice)
        #expect(result.fallbackVoice?.identifier == expectedFallback)
      default:
        Issue.record("unknown availability kind \(expectation.kind)")
      }
    }
  }

  @Test func launchOptionsTestModeAcceptsOnlyFakeTTSAndCatalog() {
    let options = LaunchOptions(arguments: ["--vocalis-test-mode"], environment: [:])
    #expect(options.runMode == .test)

    let environment = AppEnvironment(
      runMode: options.runMode,
      services: [
        FakeTTSService(),
        TTSFixtures.makeAllVoicesCatalog(),
        FakeHistoryRecording(),
      ]
    )
    #expect(environment.isTestMode)
    #expect(environment.wiresOnlyAllowedServices)
    #expect(environment.disallowedServices.isEmpty)
    #expect(environment.services.count == 3)
    #expect(environment.services.allSatisfy { $0.origin == .fake })
    #expect(environment.services.contains { $0 is FakeTTSService })
    #expect(environment.services.contains { $0 is FakeTTSVoiceCatalog })
    #expect(environment.services.contains { $0 is FakeHistoryRecording })
  }
}

private func ttsCatalog(named name: String) -> FakeTTSVoiceCatalog {
  switch name {
  case "all":
    TTSFixtures.makeAllVoicesCatalog()
  case "englishOnly":
    TTSFixtures.makeMissingPortugueseCatalog()
  case "portugueseOnly":
    TTSFixtures.makeMissingEnglishCatalog()
  case "empty":
    TTSFixtures.makeEmptyCatalog()
  default:
    FakeTTSVoiceCatalog()
  }
}

private struct TTSFixtureJSON: Decodable {
  struct Voice: Decodable {
    let identifier: String
    let name: String
    let language: String
    let quality: String
  }

  struct Utterance: Decodable {
    let text: String
    let language: String
    let voice: String?
    let rate: Double
    let pitch: Double
  }

  struct Availability: Decodable {
    let catalog: String
    let language: String
    let preferredIdentifier: String?
    let kind: String
    let voice: String?
    let fallback: String?
  }

  let version: Int
  let voices: [String: Voice]
  let voiceSets: [String: [String]]
  let utterances: [String: Utterance]
  let availability: [Availability]

  static func qualityName(_ quality: TTSVoiceQuality) -> String {
    switch quality {
    case .standard:
      "standard"
    case .enhanced:
      "enhanced"
    case .premium:
      "premium"
    }
  }
}

private func loadTTSFixtureJSON() throws -> TTSFixtureJSON {
  let data = try loadRepositoryFixtureData("TestFixtures/tts/tts-fixtures.json")
  return try JSONDecoder().decode(TTSFixtureJSON.self, from: data)
}
