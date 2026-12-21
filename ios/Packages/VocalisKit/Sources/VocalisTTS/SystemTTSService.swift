import Foundation
import VocalisContracts

/// Local text-to-speech service backed by `AVSpeechSynthesizer` (FR-056,
/// FR-057, FR-058; NFR-013).
///
/// Implements the frozen ``TTSService`` contract:
/// - ``speak(_:)`` validates first, replaces any active playback, makes the
///   utterance the replay target and returns when playback finishes, is
///   stopped, is superseded or the calling task is cancelled.
/// - ``stop()`` cancels immediately and returns to ``TTSSpeakingState/idle``
///   within the same run-loop turn while keeping the replay target.
/// - ``replay()`` repeats the last accepted utterance with the same voice,
///   rate and pitch, or throws ``TTSError/nothingToReplay``.
/// - Failures surface as typed, content-free ``TTSError`` values and leave
///   state at ``TTSSpeakingState/failed(_:)`` until the next operation.
///
/// The service never logs utterance content and writes no temporary audio
/// files (system speech only; no voice cloning). State changes are observable
/// through ``speakingState`` and ``stateChanges()``.
@MainActor
public final class SystemTTSService: TTSService {
  /// Always ``ServiceOrigin/live``.
  public nonisolated var origin: ServiceOrigin { .live }

  /// Current playback state.
  public private(set) var speakingState: TTSSpeakingState = .idle

  private let engine: any SpeechSynthesizing
  private var lastUtterance: TTSUtterance?
  private var activeGeneration: UInt64 = 0
  private var activeContinuation: CheckedContinuation<TTSError?, Never>?
  private var observers: [UUID: AsyncStream<TTSSpeakingState>.Continuation] = [:]

  /// Creates the service backed by the system speech synthesizer.
  public convenience init() {
    #if canImport(AVFoundation)
      self.init(engine: SystemSpeechEngine())
    #else
      self.init(engine: UnavailableSpeechEngine())
    #endif
  }

  /// Creates the service with an injected speech engine seam for tests.
  init(engine: any SpeechSynthesizing) {
    self.engine = engine
  }

  /// Returns a stream of speaking-state values.
  ///
  /// The stream immediately yields the current state, then yields every later
  /// state change until the stream or its task is cancelled.
  public func stateChanges() -> AsyncStream<TTSSpeakingState> {
    let (stream, continuation) = AsyncStream.makeStream(of: TTSSpeakingState.self)
    let id = UUID()
    observers[id] = continuation
    continuation.yield(speakingState)
    continuation.onTermination = { [weak self] _ in
      Task { @MainActor [weak self] in
        self?.observers.removeValue(forKey: id)
      }
    }
    return stream
  }

  public func speak(_ utterance: TTSUtterance) async throws(TTSError) {
    try utterance.validate()
    cancelCurrentPlayback()
    lastUtterance = utterance
    try await attempt(utterance)
  }

  public func stop() async {
    cancelCurrentPlayback()
    setState(.idle)
  }

  public func replay() async throws(TTSError) {
    guard let utterance = lastUtterance else {
      throw .nothingToReplay
    }
    cancelCurrentPlayback()
    try await attempt(utterance)
  }

  private func attempt(_ utterance: TTSUtterance) async throws(TTSError) {
    let generation = activeGeneration
    let request = SpeechRequest(utterance: utterance)
    let onEvent: @MainActor @Sendable (SpeechEngineEvent) -> Void = { [weak self] event in
      Task { @MainActor [weak self] in
        self?.handle(event, generation: generation)
      }
    }
    do {
      try engine.speak(request, onEvent: onEvent)
    } catch {
      let mapped = error.ttsError
      if activeGeneration == generation {
        setState(.failed(mapped))
      }
      throw mapped
    }
    guard activeGeneration == generation else {
      return
    }
    setState(.speaking)
    let failure = await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<TTSError?, Never>) in
        activeContinuation = continuation
      }
    } onCancel: {
      Task { @MainActor [weak self] in
        self?.handleTaskCancellation(generation: generation)
      }
    }
    guard generation == activeGeneration, let failure else {
      return
    }
    throw failure
  }

  private func cancelCurrentPlayback() {
    activeGeneration &+= 1
    guard let continuation = activeContinuation else {
      return
    }
    activeContinuation = nil
    engine.stop()
    continuation.resume(returning: nil)
  }

  private func handle(_ event: SpeechEngineEvent, generation: UInt64) {
    guard generation == activeGeneration, let continuation = activeContinuation else {
      return
    }
    switch event {
    case .started:
      break
    case .finished:
      activeContinuation = nil
      setState(.idle)
      continuation.resume(returning: nil)
    case .cancelled:
      activeContinuation = nil
      engine.stop()
      let failure = TTSError.synthesisFailed
      setState(.failed(failure))
      continuation.resume(returning: failure)
    case .failed(let engineError):
      activeContinuation = nil
      engine.stop()
      let failure = engineError.ttsError
      setState(.failed(failure))
      continuation.resume(returning: failure)
    }
  }

  private func handleTaskCancellation(generation: UInt64) {
    guard generation == activeGeneration, activeContinuation != nil else {
      return
    }
    cancelCurrentPlayback()
    setState(.idle)
  }

  private func setState(_ newState: TTSSpeakingState) {
    guard speakingState != newState else {
      return
    }
    speakingState = newState
    for continuation in observers.values {
      continuation.yield(newState)
    }
  }
}
