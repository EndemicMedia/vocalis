import Foundation
import Observation
import VocalisContracts

/// View model of the output card (V3-T04, FR-056, FR-058, FR-059).
///
/// Depends only on the frozen ``TTSService`` protocol: no
/// `AVSpeechSynthesizer`, AVFoundation/AVFAudio or concrete adapter type
/// crosses into `VocalisFeatures` (NFR-043, NFR-044). Tests drive it with
/// `FakeTTSService` from `VocalisTestSupport`.
///
/// State machine:
/// - ``speak(_:)`` validates the utterance, shows its text and moves to
///   ``TTSSpeakingState/speaking``; when playback ends it returns to
///   ``TTSSpeakingState/idle`` with the text still on the card (``isPaused``).
/// - ``stop()`` returns to idle at once and keeps the text for ``replay()``.
/// - ``replay()`` speaks the last accepted utterance again and follows the
///   same transitions.
/// - A failure moves to ``TTSSpeakingState/failed(_:)`` and keeps the text
///   visible; the replay control then retries, because a failed utterance
///   stays the replay target (NFR-013, NFR-034).
///
/// A generation token makes stale completions harmless: when a newer speak,
/// replay or stop starts, the older awaiting call returns without changing the
/// newer state. Errors are content-free ``TTSError`` values; no utterance text
/// reaches errors or logs (NFR-023).
@MainActor
@Observable
public final class OutputCardViewModel {
  /// Speech service the card drives. Protocol only.
  public let ttsService: any TTSService

  /// Last known playback state, mirroring ``TTSService/speakingState`` across
  /// this view model's own operations.
  public private(set) var speakingState: TTSSpeakingState = .idle

  /// Text on the card: the last utterance handed to the service, or `nil`
  /// before the first one. It is never cleared by stop, completion or failure,
  /// so spoken output always stays readable (FR-059, NFR-034).
  public private(set) var displayedText: String?

  /// Whether ``replay()`` can re-speak something. Set once an utterance was
  /// accepted (also when synthesis failed, because the failed utterance stays
  /// the replay target) and cleared when the service reports there is nothing
  /// to replay.
  public private(set) var canReplay = false

  /// Token of the newest operation. An operation only applies its result
  /// while it is still the newest, so a stale completion cannot overwrite a
  /// newer state.
  private var generation: UInt64 = 0

  /// Creates the view model around `ttsService`.
  public init(ttsService: any TTSService) {
    self.ttsService = ttsService
  }

  // MARK: Derived state

  /// Whether playback is in progress.
  public var isSpeaking: Bool {
    speakingState.isSpeaking
  }

  /// Whether nothing plays and the last text stays on the card for replay.
  /// Covers an explicit stop and natural completion; the frozen contract has
  /// no resume, so replay is the way to hear the text again.
  public var isPaused: Bool {
    speakingState.isIdle && displayedText != nil
  }

  /// Whether the card has text to show.
  public var hasDisplayedText: Bool {
    displayedText != nil
  }

  /// The failure to present, if the last known state is failed.
  public var failure: TTSError? {
    speakingState.failure
  }

  /// Whether the stop control is usable: while speaking, or to clear a
  /// failure (the contract allows stopping from a failed state).
  public var canStop: Bool {
    speakingState.isSpeaking || failure != nil
  }

  // MARK: Speech

  /// Speaks `utterance`, showing its text on the card first.
  ///
  /// An invalid utterance is rejected before the service is called, so the
  /// service keeps its current speech and replay target; the card reports the
  /// typed error. Valid utterances become the replay target even when
  /// synthesis fails, so ``replay()`` retries them.
  public func speak(_ utterance: TTSUtterance) async {
    do {
      try utterance.validate()
    } catch {
      speakingState = .failed(error)
      return
    }
    displayedText = utterance.text
    canReplay = true
    generation &+= 1
    let current = generation
    speakingState = .speaking
    do {
      try await ttsService.speak(utterance)
      guard current == generation else { return }
      speakingState = .idle
    } catch {
      guard current == generation else { return }
      speakingState = .failed(error)
    }
  }

  /// Speaks `text` in `language` with optional voice, rate and pitch.
  public func speak(
    text: String,
    language: LanguageTag,
    voice: TTSVoice? = nil,
    rate: Double = TTSUtterance.normalRate,
    pitch: Double = TTSUtterance.normalPitch
  ) async {
    await speak(
      TTSUtterance(
        text: text, language: language, voice: voice, rate: rate, pitch: pitch))
  }

  /// Stops playback and returns to idle immediately, keeping the text and
  /// the replay target.
  public func stop() async {
    generation &+= 1
    speakingState = .idle
    await ttsService.stop()
  }

  /// Speaks the last accepted utterance again, with the same text, language,
  /// voice, rate and pitch.
  public func replay() async {
    generation &+= 1
    let current = generation
    speakingState = .speaking
    do {
      try await ttsService.replay()
      guard current == generation else { return }
      speakingState = .idle
    } catch {
      guard current == generation else { return }
      if error == .nothingToReplay {
        canReplay = false
      }
      speakingState = .failed(error)
    }
  }
}
