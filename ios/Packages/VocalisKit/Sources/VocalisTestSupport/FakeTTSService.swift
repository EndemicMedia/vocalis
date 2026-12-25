#if DEBUG
  import Foundation
  import VocalisContracts

  /// One call a ``FakeTTSService`` saw, in order.
  public enum FakeTTSEvent: Hashable, Sendable {
    /// A validated `speak(_:)` call, recorded even when synthesis fails.
    case speak(TTSUtterance)

    /// A `stop()` call, recorded also when already idle or failed.
    case stop

    /// A `replay()` call that had an utterance to replay, recorded even when
    /// playback fails.
    case replay(TTSUtterance)
  }

  /// One scripted outcome for a ``FakeTTSService`` call (V3-T10).
  ///
  /// Responses are queued per operation (`speak` or `replay`) and consumed
  /// FIFO. Without a queued response the call succeeds after the fake's current
  /// ``FakeTTSService/speechDuration``.
  public enum FakeTTSResponse: Hashable, Sendable {
    /// Succeed after the fake's current ``FakeTTSService/speechDuration``.
    case success

    /// Suspend for `duration`, then succeed, leaving the configured speech
    /// duration unchanged for later calls. Use a long duration (for example
    /// `.seconds(60)`) to hold playback in ``TTSSpeakingState/speaking`` until
    /// `stop()`, a newer `speak(_:)`/`replay()`, or task cancellation.
    case delayed(Duration)

    /// Fail before playback starts with `error`. The accepted utterance stays
    /// the replay target and state becomes ``TTSSpeakingState/failed(_:)``.
    case failure(TTSError)
  }

  /// Deterministic fake for the ``TTSService`` contract (V3-T01, V3-T10).
  ///
  /// No audio, synthesizer or audio session is touched. Playback completes
  /// after the configured latency (``Duration/zero`` by default, so `speak(_:)`
  /// and `replay()` return without suspending). A non-zero duration suspends
  /// until the duration passes, ``stop()`` cancels, a newer
  /// `speak(_:)`/`replay()` supersedes it, or the calling task is cancelled.
  /// Stopped, superseded and cancelled calls return normally without changing a
  /// newer state (NFR-013).
  ///
  /// Scripted scenarios are queued FIFO per operation: ``enqueueSpeakFailure(_:)``
  /// and ``enqueueReplayFailure(_:)`` queue a one-shot typed ``TTSError``, while
  /// ``enqueueSpeakResponse(_:)``/``enqueueReplayResponse(_:)`` accept full
  /// ``FakeTTSResponse`` values (success, per-call latency or failure). A failed
  /// call leaves state ``TTSSpeakingState/failed(_:)`` and keeps the accepted
  /// utterance as the replay target, so a test can assert retry.
  ///
  /// Observation: ``events`` records every accepted `speak`, `replay` and
  /// `stop` in order; ``stateHistory`` starts with ``TTSSpeakingState/idle``
  /// and appends each state change; ``lastUtterance`` is the replay target.
  /// `waitUntilSpeaking()` resumes once playback has entered
  /// ``TTSSpeakingState/speaking``.
  public actor FakeTTSService: TTSService {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    private var activeGeneration: UInt64 = 0
    private var playbackTask: Task<Void, Never>?
    private var speakingWaiters: [CheckedContinuation<Void, Never>] = []
    private var speakResponses: [FakeTTSResponse] = []
    private var replayResponses: [FakeTTSResponse] = []

    /// Current playback state.
    public private(set) var speakingState: TTSSpeakingState = .idle

    /// Every state change, starting with ``TTSSpeakingState/idle``.
    public private(set) var stateHistory: [TTSSpeakingState] = [.idle]

    /// Every accepted call in order.
    public private(set) var events: [FakeTTSEvent] = []

    /// The last validated utterance, kept as the replay target; `nil` before
    /// the first accepted `speak(_:)`.
    public private(set) var lastUtterance: TTSUtterance?

    /// How long an unscripted (or `.success`) playback waits before completing
    /// naturally.
    public private(set) var speechDuration: Duration

    /// Number of queued scripted responses not consumed by `speak(_:)` yet.
    public var pendingSpeakResponseCount: Int {
      speakResponses.count
    }

    /// Number of queued scripted responses not consumed by `replay()` yet.
    public var pendingReplayResponseCount: Int {
      replayResponses.count
    }

    /// Creates the fake.
    ///
    /// - Parameters:
    ///   - speechDuration: Playback length for unscripted calls;
    ///     ``Duration/zero`` completes inside the call.
    public init(
      speechDuration: Duration = .zero,
      speakFailure: TTSError? = nil,
      replayFailure: TTSError? = nil
    ) {
      self.speechDuration = speechDuration
      if let speakFailure {
        speakResponses.append(.failure(speakFailure))
      }
      if let replayFailure {
        replayResponses.append(.failure(replayFailure))
      }
    }

    /// Sets how long the next and later unscripted playbacks wait.
    public func setSpeechDuration(_ duration: Duration) {
      speechDuration = duration
    }

    /// Queues `error` for the next `speak(_:)`; later calls behave normally.
    public func enqueueSpeakFailure(_ error: TTSError) {
      speakResponses.append(.failure(error))
    }

    /// Queues `error` for the next `replay()`; later calls behave normally.
    public func enqueueReplayFailure(_ error: TTSError) {
      replayResponses.append(.failure(error))
    }

    /// Queues `response` for the next `speak(_:)`.
    public func enqueueSpeakResponse(_ response: FakeTTSResponse) {
      speakResponses.append(response)
    }

    /// Appends `responses` to the `speak(_:)` queue in order.
    public func enqueueSpeakResponses(_ responses: [FakeTTSResponse]) {
      speakResponses.append(contentsOf: responses)
    }

    /// Queues `response` for the next `replay()`.
    public func enqueueReplayResponse(_ response: FakeTTSResponse) {
      replayResponses.append(response)
    }

    /// Appends `responses` to the `replay()` queue in order.
    public func enqueueReplayResponses(_ responses: [FakeTTSResponse]) {
      replayResponses.append(contentsOf: responses)
    }

    /// Suspends until state is ``TTSSpeakingState/speaking``, resuming
    /// immediately when it already is.
    public func waitUntilSpeaking() async {
      guard speakingState != .speaking else {
        return
      }
      await withCheckedContinuation { continuation in
        speakingWaiters.append(continuation)
      }
    }

    /// Cancels active playback and clears events, state history, the replay
    /// target, queued responses, queued failures and duration back to defaults.
    public func reset() {
      cancelPlayback()
      speakingState = .idle
      stateHistory = [.idle]
      events.removeAll()
      lastUtterance = nil
      speakResponses.removeAll()
      replayResponses.removeAll()
      speechDuration = .zero
    }

    public func speak(_ utterance: TTSUtterance) async throws(TTSError) {
      try utterance.validate()
      cancelPlayback()
      lastUtterance = utterance
      events.append(.speak(utterance))
      let response = takeNextResponse(&speakResponses)
      try await perform(response)
    }

    public func stop() async {
      events.append(.stop)
      cancelPlayback()
      setState(.idle)
    }

    public func replay() async throws(TTSError) {
      guard let utterance = lastUtterance else {
        throw .nothingToReplay
      }
      cancelPlayback()
      events.append(.replay(utterance))
      let response = takeNextResponse(&replayResponses)
      try await perform(response)
    }

    private func takeNextResponse(_ responses: inout [FakeTTSResponse]) -> FakeTTSResponse {
      responses.isEmpty ? .success : responses.removeFirst()
    }

    private func perform(_ response: FakeTTSResponse) async throws(TTSError) {
      switch response {
      case .failure(let failure):
        setState(.failed(failure))
        throw failure
      case .success:
        try await play(for: speechDuration)
      case .delayed(let duration):
        try await play(for: duration)
      }
    }

    private func play(for duration: Duration) async throws(TTSError) {
      setState(.speaking)
      let generation = activeGeneration
      guard duration > .zero else {
        setState(.idle)
        return
      }
      let task = Task<Void, Never> {
        do {
          try await Task.sleep(for: duration)
        } catch {}
      }
      playbackTask = task
      await withTaskCancellationHandler {
        await task.value
      } onCancel: {
        task.cancel()
      }
      guard generation == activeGeneration else {
        return
      }
      if Task.isCancelled {
        cancelPlayback()
      }
      setState(.idle)
    }

    private func cancelPlayback() {
      activeGeneration &+= 1
      playbackTask?.cancel()
      playbackTask = nil
    }

    private func setState(_ newState: TTSSpeakingState) {
      speakingState = newState
      if stateHistory.last != newState {
        stateHistory.append(newState)
      }
      if newState == .speaking {
        let waiters = speakingWaiters
        speakingWaiters.removeAll()
        for waiter in waiters {
          waiter.resume()
        }
      }
    }
  }
#endif
