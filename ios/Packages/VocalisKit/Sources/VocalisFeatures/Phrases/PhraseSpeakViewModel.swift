import Foundation
import Observation
import VocalisContracts

/// Why the last spoken phrase does not use a voice in its own language
/// (V3-T05, FR-058).
///
/// Carries system voice metadata only, never utterance text, so it is safe to
/// show and to log (NFR-023).
public enum PhraseVoiceNotice: Hashable, Sendable {
  /// No offline voice for `language` is installed; `voiceName` speaks the
  /// phrase instead.
  case usingFallback(language: LanguageTag, voiceName: String)

  /// No offline voice is installed for `language` at all. The text stays
  /// visible and the speech service may still fail with
  /// ``TTSError/voiceUnavailable``.
  case noVoiceAvailable(language: LanguageTag)
}

/// Pipeline from a phrase-bank tap to the output card and the speech service
/// (V3-T05, FR-011, FR-012, FR-056, FR-058, FR-097).
///
/// Depends only on the frozen ``TTSService`` and ``TTSVoiceCatalog``
/// protocols and value types from ``VocalisContracts``: no
/// `AVSpeechSynthesizer`, AVFoundation/AVFAudio or concrete adapter type
/// crosses into `VocalisFeatures` (NFR-043, NFR-044). No AI model is
/// involved: the phrase text is authored content, spoken by a local system
/// voice, so the flow also works with zero LLM or STT models installed
/// (FR-011, FR-012).
///
/// Flow:
/// 1. ``speak(_:)`` takes a generation token and resolves the offline voice
///    for the phrase language through ``TTSVoiceCatalog``, honoring
///    ``preferredVoiceIdentifier``. A missing language falls back to the best
///    installed voice and sets ``voiceNotice``; nothing is hidden.
/// 2. It hands the utterance to the ``OutputCardViewModel``, which owns the
///    speaking/idle/failed state machine and drives ``TTSService``.
/// 3. ``stop()``, ``replay()`` and ``retry()`` take a new token, so a slow
///    older tap can never overwrite a newer one (NFR-013).
///
/// The phrase text always stays on the card, also after a failure, and the
/// failed utterance stays the replay target: ``retry()`` runs the pipeline for
/// the phrase again, re-resolving the voice, or replays when no phrase is
/// known (NFR-034).
@MainActor
@Observable
public final class PhraseSpeakViewModel {
  /// Card state machine driven by this pipeline.
  public let outputCard: OutputCardViewModel

  /// Installed offline voices resolved on every speak.
  public let voiceCatalog: any TTSVoiceCatalog

  /// Voice picked in settings, or `nil` for the best installed voice.
  public let preferredVoiceIdentifier: String?

  /// Why the last speak could not use a voice in the phrase language, or
  /// `nil` when it used a matching voice (or no speak happened yet).
  public private(set) var voiceNotice: PhraseVoiceNotice?

  /// Phrase of the newest speak, kept so retry can run the whole pipeline
  /// again after a failure that never reached the speech service.
  public private(set) var spokenPhrase: PhraseItem?

  /// Token of the newest speak, stop, replay or retry. An operation only
  /// applies its result while it is still the newest, so stale completions
  /// are harmless.
  private var generation: UInt64 = 0

  /// History recorder, or `nil` when the host wires none.
  private let historyRecording: (any HistoryRecording)?

  /// Creates the pipeline over a speech service and a voice catalog.
  ///
  /// - Parameters:
  ///   - ttsService: Speech service, a fake in tests.
  ///   - voiceCatalog: Installed offline voices, a fake in tests.
  ///   - preferredVoiceIdentifier: Voice selected in settings, or `nil`.
  public init(
    ttsService: any TTSService,
    voiceCatalog: any TTSVoiceCatalog,
    preferredVoiceIdentifier: String? = nil,
    historyRecording: (any HistoryRecording)? = nil
  ) {
    self.outputCard = OutputCardViewModel(ttsService: ttsService)
    self.voiceCatalog = voiceCatalog
    self.preferredVoiceIdentifier = preferredVoiceIdentifier
    self.historyRecording = historyRecording
  }

  // MARK: Derived state

  /// Whether playback is in progress.
  public var isSpeaking: Bool {
    outputCard.isSpeaking
  }

  /// Last failure to present, or `nil`.
  public var failure: TTSError? {
    outputCard.failure
  }

  /// Text on the card: the last phrase handed to the pipeline, also after a
  /// failure. Never cleared by stop or completion (NFR-034).
  public var displayedText: String? {
    outputCard.displayedText
  }

  /// Whether the stop control is usable.
  public var canStop: Bool {
    outputCard.canStop
  }

  /// Whether the fallback can offer a retry: a failed utterance can be
  /// replayed, and a known phrase can be spoken again.
  public var canRetry: Bool {
    outputCard.canReplay || spokenPhrase != nil
  }

  // MARK: Pipeline

  /// Speaks `phrase` immediately: resolves its voice and drives the output
  /// card and the speech service.
  ///
  /// A newer call wins over an older one, also while the older call still
  /// waits for the voice catalog. A phrase with invalid text is rejected by
  /// the card before the service is called, so it can never start playback.
  public func speak(_ phrase: PhraseItem) async {
    generation &+= 1
    let current = generation
    spokenPhrase = phrase

    let availability = await voiceCatalog.availability(
      for: phrase.language, preferredIdentifier: preferredVoiceIdentifier)
    guard current == generation else {
      return
    }

    voiceNotice = Self.notice(for: availability)

    await outputCard.speak(
      TTSUtterance(
        text: phrase.text,
        language: phrase.language,
        voice: availability.voice
      )
    )
    await recordSpokenPhrase(phrase)
  }

  /// Says unsaved words from the editor ("Hear it"). Nothing is recorded.
  public func preview(_ content: PhraseContent) async {
    generation &+= 1
    let current = generation
    spokenPhrase = nil
    let availability = await voiceCatalog.availability(
      for: content.language, preferredIdentifier: preferredVoiceIdentifier)
    guard current == generation else { return }
    voiceNotice = Self.notice(for: availability)
    await outputCard.speak(
      TTSUtterance(text: content.text, language: content.language, voice: availability.voice))
  }

  private static func notice(for availability: VoiceAvailability) -> PhraseVoiceNotice? {
    guard case .unavailable(let language, let fallback) = availability else { return nil }
    guard let fallback else { return .noVoiceAvailable(language: language) }
    return .usingFallback(language: language, voiceName: fallback.name)
  }

  /// Records one phrase-bank utterance after a new speak starts.
  ///
  /// Replay does not record; retry speaks again and records a new utterance,
  /// matching the repository's append-only history.
  private func recordSpokenPhrase(_ phrase: PhraseItem) async {
    guard let historyRecording else { return }
    _ = try? await historyRecording.record(
      .phraseBank(
        selectedText: phrase.text,
        language: phrase.language,
        spokenAt: Date()
      )
    )
  }

  /// Stops playback and returns the card to idle, keeping the text and the
  /// replay target.
  public func stop() async {
    generation &+= 1
    await outputCard.stop()
  }

  /// Speaks the last accepted utterance again with the same voice, rate and
  /// pitch.
  public func replay() async {
    generation &+= 1
    await outputCard.replay()
  }

  /// Retries after a failure: speaks the last phrase through the whole
  /// pipeline again, so a voice installed meanwhile is picked up. Without a
  /// known phrase it replays the card's last utterance.
  public func retry() async {
    if let spokenPhrase {
      await speak(spokenPhrase)
    } else {
      await replay()
    }
  }
}
