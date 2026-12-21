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

/// Deterministic fake for the ``TTSService`` contract (V3-T01).
///
/// No audio, synthesizer or audio session is touched. Playback completes
/// after ``speechDuration`` (``Duration/zero`` by default, so `speak(_:)` and
/// `replay()` return without suspending). A non-zero duration suspends until
/// the duration passes, ``stop()`` cancels, a newer `speak(_:)`/`replay()`
/// supersedes it, or the calling task is cancelled. Stopped, superseded and
/// cancelled calls return normally without changing a newer state (NFR-013).
///
/// One-shot injection: ``enqueueSpeakFailure(_:)`` and
/// ``enqueueReplayFailure(_:)`` queue typed ``TTSError`` values consumed FIFO
/// by the next matching call. A failed call leaves state
/// ``TTSSpeakingState/failed(_:)`` and keeps the accepted utterance as the
/// replay target, so a test can assert retry.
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
  private var speakFailures: [TTSError] = []
  private var replayFailures: [TTSError] = []

  /// Current playback state.
  public private(set) var speakingState: TTSSpeakingState = .idle

  /// Every state change, starting with ``TTSSpeakingState/idle``.
  public private(set) var stateHistory: [TTSSpeakingState] = [.idle]

  /// Every accepted call in order.
  public private(set) var events: [FakeTTSEvent] = []

  /// The last validated utterance, kept as the replay target; `nil` before
  /// the first accepted `speak(_:)`.
  public private(set) var lastUtterance: TTSUtterance?

  /// How long a started playback waits before completing naturally.
  public private(set) var speechDuration: Duration

  /// Creates the fake.
  ///
  /// - Parameters:
  ///   - speechDuration: Playback length; ``Duration/zero`` completes inside
  ///     the call.
  public init(speechDuration: Duration = .zero) {
    self.speechDuration = speechDuration
  }

  /// Sets how long the next and later started playbacks wait.
  public func setSpeechDuration(_ duration: Duration) {
    speechDuration = duration
  }

  /// Queues `error` for the next `speak(_:)`; later calls behave normally.
  public func enqueueSpeakFailure(_ error: TTSError) {
    speakFailures.append(error)
  }

  /// Queues `error` for the next `replay()`; later calls behave normally.
  public func enqueueReplayFailure(_ error: TTSError) {
    replayFailures.append(error)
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
  /// target, queued failures and duration back to defaults.
  public func reset() {
    cancelPlayback()
    speakingState = .idle
    stateHistory = [.idle]
    events.removeAll()
    lastUtterance = nil
    speakFailures.removeAll()
    replayFailures.removeAll()
    speechDuration = .zero
  }

  public func speak(_ utterance: TTSUtterance) async throws(TTSError) {
    try utterance.validate()
    cancelPlayback()
    lastUtterance = utterance
    events.append(.speak(utterance))
    if !speakFailures.isEmpty {
      let failure = speakFailures.removeFirst()
      setState(.failed(failure))
      throw failure
    }
    try await play()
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
    if !replayFailures.isEmpty {
      let failure = replayFailures.removeFirst()
      setState(.failed(failure))
      throw failure
    }
    try await play()
  }

  private func play() async throws(TTSError) {
    setState(.speaking)
    let generation = activeGeneration
    guard speechDuration > .zero else {
      setState(.idle)
      return
    }
    let duration = speechDuration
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
