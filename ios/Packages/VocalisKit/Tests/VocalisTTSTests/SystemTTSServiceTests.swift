import Foundation
import Testing
import VocalisContracts

@testable import VocalisTTS

@MainActor
@Suite("SystemTTSService")
struct SystemTTSServiceTests {
  private static let voice = TTSVoice(
    identifier: "com.apple.ttsbundle.Luciana-premium",
    name: "Luciana",
    language: .brazilianPortuguese,
    quality: .premium
  )

  @Test func speakForwardsParametersAndPublishesSpeakingThenIdle() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)
    #expect(service.origin == .live)

    let utterance = TTSUtterance(
      text: "  Olá, tudo bem?  ",
      language: .brazilianPortuguese,
      voice: Self.voice,
      rate: 0.85,
      pitch: 1.4
    )
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }

    #expect(await states.next() == .speaking)
    #expect(service.speakingState == .speaking)
    #expect(engine.requests.count == 1)
    let request = try #require(engine.requests.first)
    #expect(request.text == utterance.text)
    #expect(request.language == .brazilianPortuguese)
    #expect(request.voice == Self.voice)
    #expect(request.rate == 0.85)
    #expect(request.pitch == 1.4)
    #expect(request == SpeechRequest(utterance: utterance))
    #expect(engine.stopCount == 0)

    engine.emit(.started, handlerAt: 0)
    #expect(service.speakingState == .speaking)
    engine.emit(.finished, handlerAt: 0)
    try await call.value

    #expect(service.speakingState == .idle)
    #expect(await states.next() == .idle)
  }

  @Test func speakThroughProtocolExistentialUsesNilVoiceAndMapsErrors() async throws {
    let engine = StubSpeechEngine()
    let concrete = SystemTTSService(engine: engine)
    let service: any TTSService = concrete
    #expect(service.origin == .live)
    #expect(await service.speakingState == .idle)

    var states = concrete.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Hello", language: .english)
    let call = Task {
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.first?.voice == nil)
    #expect(engine.requests.first?.text == "Hello")
    #expect(engine.requests.first?.rate == TTSUtterance.normalRate)
    #expect(engine.requests.first?.pitch == TTSUtterance.normalPitch)
    engine.emit(.finished, handlerAt: 0)
    try await call.value

    engine.startFailure = .voiceUnavailable
    await expectTTSError(.voiceUnavailable) {
      try await service.speak(utterance)
    }
    #expect(await service.speakingState == .failed(.voiceUnavailable))
    await service.stop()
    #expect(await service.speakingState == .idle)
  }

  @Test func stopCancelsActiveSpeechImmediatelyAndIgnoresStaleEvents() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Long phrase", language: .english)
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.count == 1)

    await service.stop()
    #expect(service.speakingState == .idle)
    #expect(engine.stopCount == 1)
    #expect(await states.next() == .idle)
    try await call.value

    engine.emit(.failed(.audioUnavailable), handlerAt: 0)
    engine.emit(.cancelled, handlerAt: 0)
    engine.emit(.finished, handlerAt: 0)
    #expect(service.speakingState == .idle)
    #expect(engine.requests.count == 1)
  }

  @Test func supersedingSpeakCancelsOldSpeechWithoutStaleIdle() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let first = TTSUtterance(text: "First", language: .english)
    let second = TTSUtterance(text: "Second", language: .brazilianPortuguese)
    let firstCall = Task { @MainActor in
      try await service.speak(first)
    }
    #expect(await states.next() == .speaking)

    let secondCall = Task { @MainActor in
      try await service.speak(second)
    }
    await engine.waitForRequests(atLeast: 2)
    try await firstCall.value

    #expect(service.speakingState == .speaking)
    #expect(engine.stopCount == 1)
    #expect(engine.requests.map(\.text) == ["First", "Second"])

    engine.emit(.finished, handlerAt: 0)
    engine.emit(.cancelled, handlerAt: 0)
    #expect(service.speakingState == .speaking)

    engine.emit(.finished, handlerAt: 1)
    try await secondCall.value

    #expect(service.speakingState == .idle)
    #expect(await states.next() == .idle)
  }

  @Test func failingSupersedingSpeakCancelsOldAndReportsFailure() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let first = TTSUtterance(text: "First", language: .english)
    let second = TTSUtterance(text: "Second", language: .english)
    let firstCall = Task { @MainActor in
      try await service.speak(first)
    }
    #expect(await states.next() == .speaking)

    engine.startFailure = .audioUnavailable
    let secondCall = Task { @MainActor in
      try await service.speak(second)
    }
    await engine.waitForRequests(atLeast: 2)
    try await firstCall.value
    #expect(await states.next() == .failed(.audioUnavailable))
    await expectTTSError(.audioUnavailable) {
      try await secondCall.value
    }

    #expect(service.speakingState == .failed(.audioUnavailable))
    #expect(engine.stopCount == 1)
    #expect(engine.requests.map(\.text) == ["First", "Second"])
  }

  @Test func callerCancellationStopsPlaybackAndReturnsNormally() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Cancel me", language: .english)
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)

    call.cancel()
    try await call.value

    #expect(service.speakingState == .idle)
    #expect(engine.stopCount == 1)
    #expect(await states.next() == .idle)

    engine.emit(.finished, handlerAt: 0)
    engine.emit(.failed(.synthesisFailed), handlerAt: 0)
    #expect(service.speakingState == .idle)
  }

  @Test func replayRequiresAcceptedUtteranceAndRepeatsLast() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    await expectTTSError(.nothingToReplay) {
      try await service.replay()
    }
    #expect(service.speakingState == .idle)
    #expect(engine.requests.isEmpty)

    let utterance = TTSUtterance(
      text: "Replay me",
      language: .brazilianPortuguese,
      voice: Self.voice,
      rate: 0.3,
      pitch: 1.8
    )
    let speakCall = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)
    engine.emit(.finished, handlerAt: 0)
    try await speakCall.value
    #expect(await states.next() == .idle)

    let replayCall = Task { @MainActor in
      try await service.replay()
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.count == 2)
    #expect(engine.requests[1] == engine.requests[0])
    engine.emit(.finished, handlerAt: 1)
    try await replayCall.value
    #expect(service.speakingState == .idle)
    #expect(await states.next() == .idle)
  }

  @Test func stopWhileIdleClearsFailureAndKeepsReplayTarget() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    let utterance = TTSUtterance(
      text: "Retry me",
      language: .english,
      voice: Self.voice,
      rate: 0.6,
      pitch: 0.9
    )

    engine.startFailure = .voiceUnavailable
    await expectTTSError(.voiceUnavailable) {
      try await service.speak(utterance)
    }
    #expect(service.speakingState == .failed(.voiceUnavailable))
    #expect(engine.requests.count == 1)

    await service.stop()
    #expect(service.speakingState == .idle)
    await service.stop()
    #expect(service.speakingState == .idle)

    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)
    let replayCall = Task { @MainActor in
      try await service.replay()
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.count == 2)
    #expect(engine.requests[1] == engine.requests[0])
    engine.emit(.finished, handlerAt: 0)
    try await replayCall.value
    #expect(service.speakingState == .idle)
    #expect(await states.next() == .idle)
  }

  @Test func invalidSpeakLeavesActivePlaybackAndReplayTargetUntouched() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let accepted = TTSUtterance(text: "Accepted", language: .english)
    let call = Task { @MainActor in
      try await service.speak(accepted)
    }
    #expect(await states.next() == .speaking)

    let invalidUtterances: [(TTSUtterance, TTSError)] = [
      (TTSUtterance(text: " \n\t ", language: .english), .emptyText),
      (
        TTSUtterance(text: String(repeating: "a", count: 1_001), language: .english),
        .textTooLong(limit: 1_000)
      ),
      (TTSUtterance(text: "Hi", language: .english, rate: -0.01), .invalidRate),
      (TTSUtterance(text: "Hi", language: .english, rate: 1.01), .invalidRate),
      (TTSUtterance(text: "Hi", language: .english, rate: Double.nan), .invalidRate),
      (TTSUtterance(text: "Hi", language: .english, pitch: 0.49), .invalidPitch),
      (TTSUtterance(text: "Hi", language: .english, pitch: 2.01), .invalidPitch),
      (TTSUtterance(text: "Hi", language: .english, pitch: Double.infinity), .invalidPitch),
    ]
    for (utterance, expected) in invalidUtterances {
      await expectTTSError(expected) {
        try await service.speak(utterance)
      }
    }

    #expect(service.speakingState == .speaking)
    #expect(engine.requests.count == 1)
    #expect(engine.stopCount == 0)

    engine.emit(.finished, handlerAt: 0)
    try await call.value
    #expect(await states.next() == .idle)

    let replayCall = Task { @MainActor in
      try await service.replay()
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.count == 2)
    #expect(engine.requests[1] == engine.requests[0])
    engine.emit(.finished, handlerAt: 1)
    try await replayCall.value
  }

  @Test(arguments: [
    (SpeechEngineError.voiceUnavailable, TTSError.voiceUnavailable),
    (SpeechEngineError.audioUnavailable, TTSError.audioUnavailable),
    (SpeechEngineError.synthesisFailed, TTSError.synthesisFailed),
  ])
  func startFailuresMapToTypedErrorsAndReplayRetries(
    engineFailure: SpeechEngineError,
    expected: TTSError
  ) async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    let utterance = TTSUtterance(text: "Map me", language: .english)

    engine.startFailure = engineFailure
    await expectTTSError(expected) {
      try await service.speak(utterance)
    }
    #expect(service.speakingState == .failed(expected))
    #expect(engine.requests.count == 1)

    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .failed(expected))
    let replayCall = Task { @MainActor in
      try await service.replay()
    }
    #expect(await states.next() == .speaking)
    #expect(engine.requests.count == 2)
    #expect(engine.requests[1] == engine.requests[0])
    engine.emit(.finished, handlerAt: 0)
    try await replayCall.value
    #expect(service.speakingState == .idle)
    #expect(await states.next() == .idle)
  }

  @Test func engineFailureEventMapsToTypedErrorAndFailedState() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Fail later", language: .english)
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)

    engine.emit(.failed(.audioUnavailable), handlerAt: 0)
    #expect(await states.next() == .failed(.audioUnavailable))
    #expect(engine.stopCount == 1)
    await expectTTSError(.audioUnavailable) {
      try await call.value
    }
    #expect(service.speakingState == .failed(.audioUnavailable))
  }

  @Test func unexpectedCancelEventMapsToSynthesisFailed() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Cancel unexpectedly", language: .english)
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)

    engine.emit(.cancelled, handlerAt: 0)
    #expect(await states.next() == .failed(.synthesisFailed))
    #expect(engine.stopCount == 1)
    await expectTTSError(.synthesisFailed) {
      try await call.value
    }
    #expect(service.speakingState == .failed(.synthesisFailed))
  }

  @Test func stateChangesReplaysCurrentStateAndFansOutToSubscribers() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var first = service.stateChanges().makeAsyncIterator()
    var second = service.stateChanges().makeAsyncIterator()
    #expect(await first.next() == .idle)
    #expect(await second.next() == .idle)

    let utterance = TTSUtterance(text: "Observe", language: .english)
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await first.next() == .speaking)
    #expect(await second.next() == .speaking)

    var late = service.stateChanges().makeAsyncIterator()
    #expect(await late.next() == .speaking)

    engine.emit(.finished, handlerAt: 0)
    try await call.value
    #expect(await first.next() == .idle)
    #expect(await second.next() == .idle)
    #expect(await late.next() == .idle)
  }

  @Test func speakToSpeakingStateMeetsStartLatencyBudgetOnHost() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    var states = service.stateChanges().makeAsyncIterator()
    #expect(await states.next() == .idle)

    let utterance = TTSUtterance(text: "Latency check", language: .english)
    let clock = ContinuousClock()
    let start = clock.now
    let call = Task { @MainActor in
      try await service.speak(utterance)
    }
    #expect(await states.next() == .speaking)
    let elapsed = clock.now - start
    #expect(elapsed < .milliseconds(300))

    engine.emit(.finished, handlerAt: 0)
    try await call.value
  }

  /// What the engine reports for an interruption or a lost audio route.
  @Test func disruptedPlaybackFailsTheCallAndCanBeReplayed() async throws {
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    let call = Task { @MainActor in
      await expectTTSError(.audioUnavailable) {
        try await service.speak(TTSUtterance(text: "Cut off", language: .english))
      }
    }
    await engine.waitForRequests(atLeast: 1)

    engine.emit(.failed(.audioUnavailable), handlerAt: 0)
    await call.value

    #expect(service.speakingState == .failed(.audioUnavailable))
    #expect(engine.stopCount == 1)

    let replay = Task { @MainActor in try await service.replay() }
    await engine.waitForRequests(atLeast: 2)
    #expect(engine.requests.map(\.text) == ["Cut off", "Cut off"])
    engine.emit(.finished, handlerAt: 1)
    try await replay.value
    #expect(service.speakingState == .idle)
  }

  #if canImport(AVFoundation)
    @Test func defaultInitializerBuildsLiveServiceWithoutStartingAudio() async {
      let service = SystemTTSService()
      #expect(service.origin == .live)
      #expect(service.speakingState == .idle)
      await service.stop()
      #expect(service.speakingState == .idle)
      await expectTTSError(.nothingToReplay) {
        try await service.replay()
      }
    }
  #endif
}
