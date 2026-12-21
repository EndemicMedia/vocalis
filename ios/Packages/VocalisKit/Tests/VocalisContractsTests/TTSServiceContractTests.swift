import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Asserts `operation` throws `expected` and records an issue otherwise.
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

@Suite("V3 contract freeze compile checks")
struct V3ContractCompileTests {
  @Test func fakesSatisfyFrozenProtocolsAndTestEnvironment() async {
    let ttsFake = FakeTTSService()
    let catalogFake = FakeTTSVoiceCatalog()
    let recordingFake = FakeHistoryRecording()
    let tts: any TTSService = ttsFake
    let catalog: any TTSVoiceCatalog = catalogFake
    let recording: any HistoryRecording = recordingFake

    #expect(tts.origin == .fake)
    #expect(catalog.origin == .fake)
    #expect(recording.origin == .fake)
    #expect(await ttsFake.speakingState == .idle)
    #expect(await catalogFake.availableVoices().isEmpty)
    #expect(await recordingFake.calls.isEmpty)

    let environment = AppEnvironment(
      runMode: .test,
      services: [tts, catalog, recording]
    )
    #expect(environment.wiresOnlyAllowedServices)
    #expect(environment.isTestMode)
  }
}

@Suite("TTSService contract and fake")
struct TTSServiceContractTests {
  @Test func speakRecordsEventAndTransitionsState() async throws {
    let service = FakeTTSService()
    let utterance = TTSUtterance(
      text: "  Olá, tudo bem?  ",
      language: .brazilianPortuguese
    )

    try await service.speak(utterance)

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle, .speaking, .idle])
    #expect(await service.events == [.speak(utterance)])
    #expect(await service.lastUtterance == utterance)
  }

  @Test func validationRejectsInvalidTextRateAndPitch() {
    #expect(throws: TTSError.emptyText) {
      try TTSUtterance(text: "", language: .english).validate()
    }
    #expect(throws: TTSError.emptyText) {
      try TTSUtterance(text: " \n\t ", language: .brazilianPortuguese).validate()
    }
    #expect(throws: TTSError.textTooLong(limit: 1_000)) {
      try TTSUtterance(text: String(repeating: "a", count: 1_001), language: .english).validate()
    }

    for rate in [-0.01, 1.01, Double.nan, Double.infinity, -Double.infinity] {
      #expect(throws: TTSError.invalidRate) {
        try TTSUtterance(text: "Hello", language: .english, rate: rate).validate()
      }
    }
    for pitch in [0.49, 2.01, Double.nan, Double.infinity, -Double.infinity] {
      #expect(throws: TTSError.invalidPitch) {
        try TTSUtterance(text: "Hello", language: .english, pitch: pitch).validate()
      }
    }
  }

  @Test func validationAcceptsBoundsAndKeepsDefaultsVerbatim() throws {
    let defaultUtterance = TTSUtterance(text: " Hello ", language: .english)
    #expect(defaultUtterance.text == " Hello ")
    #expect(defaultUtterance.voice == nil)
    #expect(defaultUtterance.rate == TTSUtterance.normalRate)
    #expect(defaultUtterance.pitch == TTSUtterance.normalPitch)
    #expect(TTSUtterance.normalRate == 0.5)
    #expect(TTSUtterance.normalPitch == 1.0)
    #expect(throws: Never.self) {
      try defaultUtterance.validate()
    }

    let bounds = [
      TTSUtterance(
        text: String(repeating: "a", count: 1_000),
        language: .english,
        rate: TTSUtterance.minimumRate,
        pitch: TTSUtterance.minimumPitch
      ),
      TTSUtterance(
        text: "Hi",
        language: .english,
        rate: TTSUtterance.maximumRate,
        pitch: TTSUtterance.maximumPitch
      ),
    ]
    for utterance in bounds {
      #expect(throws: Never.self) {
        try utterance.validate()
      }
    }
  }

  @Test func invalidSpeakLeavesStateEventsAndReplayTargetUntouched() async throws {
    let service = FakeTTSService()
    let accepted = TTSUtterance(text: "Accepted", language: .english)
    try await service.speak(accepted)

    let invalidUtterances: [(TTSUtterance, TTSError)] = [
      (TTSUtterance(text: "   ", language: .english), .emptyText),
      (
        TTSUtterance(text: String(repeating: "a", count: 1_001), language: .english),
        .textTooLong(limit: 1_000)
      ),
      (TTSUtterance(text: "Hi", language: .english, rate: -0.2), .invalidRate),
      (TTSUtterance(text: "Hi", language: .english, pitch: 2.5), .invalidPitch),
    ]
    for (utterance, error) in invalidUtterances {
      await expectTTSError(error) {
        try await service.speak(utterance)
      }
    }

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle, .speaking, .idle])
    #expect(await service.events == [.speak(accepted)])
    #expect(await service.lastUtterance == accepted)
  }

  @Test func stopCancelsActiveSpeechAndReturnsToIdle() async throws {
    let service = FakeTTSService(speechDuration: .seconds(60))
    let utterance = TTSUtterance(text: "Long phrase", language: .english)
    let speaking = Task {
      try await service.speak(utterance)
    }

    await service.waitUntilSpeaking()
    #expect(await service.speakingState == .speaking)
    await service.stop()
    try await speaking.value

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle, .speaking, .idle])
    #expect(await service.events == [.speak(utterance), .stop])
    #expect(await service.lastUtterance == utterance)
  }

  @Test func supersedingSpeakCancelsOldSpeechWithoutStaleIdle() async throws {
    let service = FakeTTSService(speechDuration: .seconds(60))
    let first = TTSUtterance(text: "First", language: .english)
    let second = TTSUtterance(text: "Second", language: .english)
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
    #expect(await service.events == [.speak(first), .speak(second)])

    await service.stop()
    try await secondCall.value

    #expect(await service.speakingState == .idle)
    #expect(await service.events == [.speak(first), .speak(second), .stop])
  }

  @Test func callerCancellationEndsPlaybackNormallyAndReturnsIdle() async throws {
    let service = FakeTTSService(speechDuration: .seconds(60))
    let utterance = TTSUtterance(text: "Cancel me", language: .english)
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

  @Test func replayRequiresAcceptedUtteranceThenRepeatsLast() async throws {
    let service = FakeTTSService()
    let utterance = TTSUtterance(text: "Replay me", language: .brazilianPortuguese)

    await expectTTSError(.nothingToReplay) {
      try await service.replay()
    }
    #expect(await service.events.isEmpty)
    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle])

    try await service.speak(utterance)
    try await service.replay()

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle, .speaking, .idle, .speaking, .idle])
    #expect(await service.events == [.speak(utterance), .replay(utterance)])
    #expect(await service.lastUtterance == utterance)
  }

  @Test func injectedSpeakFailureSetsFailedAndReplayRetries() async throws {
    let service = FakeTTSService()
    let utterance = TTSUtterance(text: "Retry me", language: .english)
    await service.enqueueSpeakFailure(.synthesisFailed)
    await service.enqueueSpeakFailure(.audioUnavailable)

    await expectTTSError(.synthesisFailed) {
      try await service.speak(utterance)
    }
    #expect(await service.speakingState == .failed(.synthesisFailed))
    #expect(await service.lastUtterance == utterance)
    #expect(await service.events == [.speak(utterance)])

    await expectTTSError(.audioUnavailable) {
      try await service.speak(utterance)
    }
    #expect(await service.speakingState == .failed(.audioUnavailable))
    #expect(await service.events == [.speak(utterance), .speak(utterance)])

    try await service.replay()

    #expect(await service.speakingState == .idle)
    #expect(await service.events == [.speak(utterance), .speak(utterance), .replay(utterance)])
    #expect(await service.lastUtterance == utterance)
  }

  @Test func injectedReplayFailureKeepsReplayTargetAndIsOneShot() async throws {
    let service = FakeTTSService()
    let utterance = TTSUtterance(text: "Replay retry", language: .english)
    try await service.speak(utterance)
    await service.enqueueReplayFailure(.voiceUnavailable)

    await expectTTSError(.voiceUnavailable) {
      try await service.replay()
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))
    #expect(await service.lastUtterance == utterance)
    #expect(await service.events == [.speak(utterance), .replay(utterance)])

    try await service.replay()

    #expect(await service.speakingState == .idle)
    #expect(
      await service.events == [
        .speak(utterance), .replay(utterance), .replay(utterance),
      ])
    #expect(
      await service.stateHistory == [
        .idle, .speaking, .idle, .failed(.voiceUnavailable), .speaking, .idle,
      ])
  }

  @Test func stopWhileIdleOrFailedClearsFailureAndKeepsReplayTarget() async throws {
    let service = FakeTTSService()
    let utterance = TTSUtterance(text: "Stop me", language: .english)

    await service.stop()
    #expect(await service.speakingState == .idle)
    #expect(await service.events == [.stop])
    #expect(await service.stateHistory == [.idle])

    await service.enqueueSpeakFailure(.voiceUnavailable)
    await expectTTSError(.voiceUnavailable) {
      try await service.speak(utterance)
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))

    await service.stop()
    #expect(await service.speakingState == .idle)
    #expect(await service.lastUtterance == utterance)
    #expect(await service.events == [.stop, .speak(utterance), .stop])

    try await service.replay()
    #expect(await service.speakingState == .idle)
    #expect(await service.lastUtterance == utterance)
  }

  @Test func stateHelpersAndErrorCodesAreContentFree() {
    #expect(TTSSpeakingState.idle.isIdle)
    #expect(!TTSSpeakingState.idle.isSpeaking)
    #expect(TTSSpeakingState.idle.failure == nil)
    #expect(!TTSSpeakingState.speaking.isIdle)
    #expect(TTSSpeakingState.speaking.isSpeaking)
    #expect(TTSSpeakingState.speaking.failure == nil)
    #expect(!TTSSpeakingState.failed(.emptyText).isIdle)
    #expect(!TTSSpeakingState.failed(.emptyText).isSpeaking)
    #expect(TTSSpeakingState.failed(.emptyText).failure == .emptyText)

    let errors: [(TTSError, String)] = [
      (.emptyText, "empty-text"),
      (.textTooLong(limit: 1_000), "text-too-long"),
      (.invalidRate, "invalid-rate"),
      (.invalidPitch, "invalid-pitch"),
      (.nothingToReplay, "nothing-to-replay"),
      (.voiceUnavailable, "voice-unavailable"),
      (.synthesisFailed, "synthesis-failed"),
      (.audioUnavailable, "audio-unavailable"),
    ]
    for (error, code) in errors {
      #expect(error.code == code)
    }
    #expect(Set(errors.map(\.0)).count == errors.count)
    #expect(Set(errors.map(\.1)).count == errors.count)
  }

  @Test func resetReturnsFakeToFreshState() async throws {
    let service = FakeTTSService(speechDuration: .seconds(30))
    let utterance = TTSUtterance(text: "Reset me", language: .english)
    let call = Task {
      try await service.speak(utterance)
    }
    await service.waitUntilSpeaking()
    await service.reset()
    try await call.value

    #expect(await service.speakingState == .idle)
    #expect(await service.stateHistory == [.idle])
    #expect(await service.events.isEmpty)
    #expect(await service.lastUtterance == nil)
    #expect(await service.speechDuration == .zero)
    await expectTTSError(.nothingToReplay) {
      try await service.replay()
    }
  }
}
