import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// View-model tests of the output card against the V3-T01 "FakeTTSService"
/// (V3-T04). Every call goes through the frozen `TTSService` protocol, so the
/// card is exercised against the contract only (NFR-043, NFR-044).
@Suite("OutputCardViewModel")
@MainActor
struct OutputCardViewModelTests {
  private static let hello = TTSUtterance(text: "Hello!", language: .english)
  private static let portuguese = TTSUtterance(
    text: "Olá, tudo bem?", language: .brazilianPortuguese)

  private func makeViewModel(
    speechDuration: Duration = .zero
  ) -> (OutputCardViewModel, FakeTTSService) {
    let tts = FakeTTSService(speechDuration: speechDuration)
    return (OutputCardViewModel(ttsService: tts), tts)
  }

  // MARK: Initial state

  @Test func initialStateIsEmptyAndIdle() async {
    let (viewModel, _) = makeViewModel()
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.displayedText == nil)
    #expect(!viewModel.hasDisplayedText)
    #expect(!viewModel.isPaused)
    #expect(!viewModel.isSpeaking)
    #expect(!viewModel.canReplay)
    #expect(!viewModel.canStop)
    #expect(viewModel.failure == nil)
  }

  // MARK: Speak

  @Test func speakShowsTextAndEndsPausedWithReplay() async {
    let (viewModel, tts) = makeViewModel()
    await viewModel.speak(Self.hello)
    #expect(viewModel.displayedText == "Hello!")
    #expect(viewModel.hasDisplayedText)
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.isPaused)
    #expect(!viewModel.isSpeaking)
    #expect(viewModel.canReplay)
    #expect(!viewModel.canStop)
    let events = await tts.events
    #expect(events == [.speak(Self.hello)])
    let history = await tts.stateHistory
    #expect(history == [.idle, .speaking, .idle])
  }

  @Test func speakIsSpeakingWhilePlaybackRuns() async {
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))
    let task = Task { await viewModel.speak(Self.portuguese) }
    await tts.waitUntilSpeaking()
    #expect(viewModel.isSpeaking)
    #expect(!viewModel.isPaused)
    #expect(viewModel.canStop)
    #expect(viewModel.displayedText == "Olá, tudo bem?")
    await viewModel.stop()
    await task.value
  }

  @Test func convenienceSpeakBuildsUtteranceWithParameters() async {
    let (viewModel, tts) = makeViewModel()
    await viewModel.speak(
      text: "Olá", language: .brazilianPortuguese, rate: 0.4, pitch: 1.2)
    let last = await tts.lastUtterance
    #expect(
      last
        == TTSUtterance(
          text: "Olá", language: .brazilianPortuguese, rate: 0.4, pitch: 1.2))
    #expect(viewModel.displayedText == "Olá")
  }

  // MARK: Stop

  @Test func stopReturnsToIdleImmediatelyAndKeepsText() async {
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))
    let task = Task { await viewModel.speak(Self.hello) }
    await tts.waitUntilSpeaking()
    await viewModel.stop()
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.isPaused)
    #expect(viewModel.displayedText == "Hello!")
    #expect(viewModel.canReplay)
    await task.value
    // The stale speak completion must not overwrite the stopped state.
    #expect(viewModel.speakingState == .idle)
    let events = await tts.events
    #expect(events == [.speak(Self.hello), .stop])
  }

  @Test func stopClearsFailureAndKeepsReplayTarget() async {
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.synthesisFailed)
    await viewModel.speak(Self.hello)
    #expect(viewModel.failure == .synthesisFailed)
    #expect(viewModel.canStop)
    await viewModel.stop()
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.failure == nil)
    #expect(viewModel.canReplay)
    #expect(viewModel.displayedText == "Hello!")
  }

  // MARK: Replay

  @Test func replaySpeaksLastUtteranceAgain() async {
    let (viewModel, tts) = makeViewModel()
    await viewModel.speak(Self.hello)
    await viewModel.replay()
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.isPaused)
    let events = await tts.events
    #expect(events == [.speak(Self.hello), .replay(Self.hello)])
  }

  @Test func replayWithoutUtteranceFailsAndDisablesReplay() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.replay()
    #expect(viewModel.speakingState == .failed(.nothingToReplay))
    #expect(viewModel.failure == .nothingToReplay)
    #expect(!viewModel.canReplay)
    #expect(viewModel.displayedText == nil)
  }

  // MARK: Errors

  @Test func speakFailureKeepsTextAndReplayRetriesIt() async {
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.voiceUnavailable)
    await viewModel.speak(Self.hello)
    #expect(viewModel.speakingState == .failed(.voiceUnavailable))
    #expect(viewModel.displayedText == "Hello!")
    #expect(viewModel.canReplay)
    #expect(viewModel.canStop)
    await viewModel.replay()
    #expect(viewModel.speakingState == .idle)
    let events = await tts.events
    #expect(events == [.speak(Self.hello), .replay(Self.hello)])
  }

  @Test func replayFailureKeepsReplayTargetForAnotherTry() async {
    let (viewModel, tts) = makeViewModel()
    await viewModel.speak(Self.hello)
    await tts.enqueueReplayFailure(.audioUnavailable)
    await viewModel.replay()
    #expect(viewModel.speakingState == .failed(.audioUnavailable))
    #expect(viewModel.canReplay)
    await viewModel.replay()
    #expect(viewModel.speakingState == .idle)
  }

  @Test func invalidUtteranceNeverReachesServiceOrCardText() async {
    let (viewModel, tts) = makeViewModel()
    await viewModel.speak(TTSUtterance(text: "   ", language: .english))
    #expect(viewModel.speakingState == .failed(.emptyText))
    #expect(viewModel.displayedText == nil)
    #expect(!viewModel.canReplay)
    let events = await tts.events
    #expect(events.isEmpty)
  }

  @Test func invalidUtteranceAfterSpeechKeepsEarlierTextAndReplay() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.speak(Self.hello)
    await viewModel.speak(
      TTSUtterance(text: "Hello!", language: .english, rate: 2))
    #expect(viewModel.speakingState == .failed(.invalidRate))
    #expect(viewModel.displayedText == "Hello!")
    #expect(viewModel.canReplay)
  }

  // MARK: Ownership and announcements

  @Test func invalidSpeakDuringPlaybackWinsOverStaleCompletion() async {
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))
    let first = Task { await viewModel.speak(Self.hello) }
    await tts.waitUntilSpeaking()
    await viewModel.speak(TTSUtterance(text: "   ", language: .english))
    #expect(viewModel.speakingState == .failed(.emptyText))
    // End the first playback without going through the view model, so its
    // stale completion returns while the failure is the newest state.
    await tts.stop()
    await first.value
    #expect(viewModel.speakingState == .failed(.emptyText))
    #expect(viewModel.displayedText == "Hello!")
  }

  @Test func speakAdoptsServiceStateChangedElsewhere() async {
    let service = SupersededTTSService()
    let viewModel = OutputCardViewModel(ttsService: service)
    await viewModel.speak(Self.hello)
    // The service was already speaking again when speak returned; the card
    // must not claim idle.
    #expect(viewModel.speakingState == .speaking)
    #expect(viewModel.isSpeaking)
  }

  @Test func repeatedIdenticalFailureCountsAsANewChange() async {
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.synthesisFailed)
    await viewModel.speak(Self.hello)
    let firstCount = viewModel.stateChangeCount
    #expect(viewModel.speakingState == .failed(.synthesisFailed))
    await tts.enqueueSpeakFailure(.synthesisFailed)
    await viewModel.speak(Self.hello)
    #expect(viewModel.speakingState == .failed(.synthesisFailed))
    #expect(viewModel.stateChangeCount > firstCount)
  }
}

/// Service that reports speaking again by the time `speak` returns, as when
/// another owner superseded the utterance. Used to prove the view model
/// reconciles with the service after awaits (V3-T04 review).
private actor SupersededTTSService: TTSService {
  nonisolated var origin: ServiceOrigin { .fake }

  private(set) var speakingState: TTSSpeakingState = .idle

  func speak(_ utterance: TTSUtterance) async throws(TTSError) {
    speakingState = .speaking
  }

  func stop() async {
    speakingState = .idle
  }

  func replay() async throws(TTSError) {
    speakingState = .speaking
  }
}
