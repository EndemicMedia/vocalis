#if DEBUG
  import Foundation
  import VocalisContracts

  /// Outcome of one phrase speak, replay or retry through
  /// ``V3TTSFlowHarness`` (V3-T11).
  public enum V3TTSFlowOutcome: Equatable, Sendable {
    /// Playback completed or ended normally.
    case completed

    /// Playback was stopped, superseded or cancelled by the caller. The call
    /// returned normally and stale state did not overwrite a newer operation
    /// (NFR-013).
    case cancelled

    /// The phrase was rejected, no voice was installed, or the speech service
    /// failed. The typed error never carries utterance text (NFR-023).
    case failed(TTSError)
  }

  /// Test-only phrase-speak flow over the frozen V3 protocols (V3-T11).
  ///
  /// Models the wiring between a phrase selection, the local voice catalog, the
  /// history recorder and the speech service so unit, integration and hosted
  /// tests can exercise the full flow deterministically without app wiring:
  ///
  /// 1. Validates the utterance before touching state, catalog, history or TTS.
  /// 2. Resolves the offline voice through ``TTSVoiceCatalog``, honoring a
  ///    preferred identifier and using the catalog fallback when the language is
  ///    missing. With no voice at all the text stays visible and state becomes
  ///    ``TTSSpeakingState/failed(_:)`` with ``TTSError/voiceUnavailable``.
  /// 3. Records exactly one phrase-bank history entry through
  ///    ``HistoryRecording`` for an accepted speak, with the supplied
  ///    `spokenAt`. Replay and retry never record again. History disabled
  ///    returns ``HistoryAppendResult/historyDisabled`` and still speaks;
  ///    history store errors are captured in ``lastHistoryError`` and do not
  ///    block speech.
  /// 4. Drives ``TTSService`` and mirrors its state, generation-token protected
  ///    so a stopped or superseded speak never overwrites a newer operation.
  ///
  /// The displayed text and language are retained after completion, stop and
  /// failure (NFR-034). This is test support, not production code; it touches no
  /// audio, model or network API and logs nothing.
  public actor V3TTSFlowHarness {
    /// Speech service driven by the flow.
    public nonisolated let ttsService: any TTSService

    /// Offline voice catalog resolved on every phrase speak.
    public nonisolated let voiceCatalog: any TTSVoiceCatalog

    /// History recorder called once per accepted phrase speak.
    public nonisolated let historyRecording: any HistoryRecording

    private let now: @Sendable () -> Date
    private var generation: UInt64 = 0

    /// Current playback state mirrored from ``ttsService`` and the flow.
    public private(set) var speakingState: TTSSpeakingState = .idle

    /// Last accepted utterance text shown on the card, kept on stop and failure.
    public private(set) var displayedText: String?

    /// Language of ``displayedText``.
    public private(set) var displayedLanguage: LanguageTag?

    /// Whether ``replay()`` can speak an accepted utterance again.
    public private(set) var canReplay = false

    /// Voice availability resolved by the latest phrase speak.
    public private(set) var lastVoiceAvailability: VoiceAvailability?

    /// Repository result of the latest accepted phrase speak, or `nil` when no
    /// accepted speak happened or history recording failed.
    public private(set) var lastHistoryResult: HistoryAppendResult?

    /// History store error from the latest accepted phrase speak, or `nil`.
    public private(set) var lastHistoryError: RepositoryError?

    /// How many times ``speakingState`` was applied, including repeated equal
    /// states. Mirrors the output card's state-change counter.
    public private(set) var stateChangeCount = 0

    /// Creates a harness over the frozen V3 protocols.
    ///
    /// - Parameters:
    ///   - ttsService: Speech service, a fake in tests.
    ///   - voiceCatalog: Installed offline voices, a fake in tests.
    ///   - historyRecording: History sink, a fake or `HistoryRecorder` in tests.
    ///   - now: Timestamp source when `spokenAt` is omitted. Defaults to
    ///     ``LocalDataFixtures/referenceDate`` for deterministic runs.
    public init(
      ttsService: any TTSService,
      voiceCatalog: any TTSVoiceCatalog,
      historyRecording: any HistoryRecording,
      now: @escaping @Sendable () -> Date = { LocalDataFixtures.referenceDate }
    ) {
      self.ttsService = ttsService
      self.voiceCatalog = voiceCatalog
      self.historyRecording = historyRecording
      self.now = now
    }

    /// Whether playback is in progress.
    public var isSpeaking: Bool {
      speakingState.isSpeaking
    }

    /// Whether nothing plays and the last text stays readable for replay.
    public var isPaused: Bool {
      speakingState.isIdle && displayedText != nil
    }

    /// Failure of the current state, or `nil`.
    public var failure: TTSError? {
      speakingState.failure
    }

    /// Speaks a phrase bank item through the same flow as ``speakPhrase``.
    @discardableResult
    public func speak(
      phrase: PhraseItem,
      preferredVoiceIdentifier: String? = nil,
      rate: Double = TTSUtterance.normalRate,
      pitch: Double = TTSUtterance.normalPitch,
      spokenAt: Date? = nil
    ) async -> V3TTSFlowOutcome {
      await speakPhrase(
        text: phrase.text,
        language: phrase.language,
        preferredVoiceIdentifier: preferredVoiceIdentifier,
        rate: rate,
        pitch: pitch,
        spokenAt: spokenAt
      )
    }

    /// Speaks `text` in `language` through the catalog, history and TTS flow.
    ///
    /// Takes a generation token before validation, so an invalid utterance or a
    /// newer tap also wins over an older in-flight completion. Returns
    /// ``V3TTSFlowOutcome/cancelled`` when playback was stopped, superseded or
    /// cancelled by the caller.
    @discardableResult
    public func speakPhrase(
      text: String,
      language: LanguageTag,
      preferredVoiceIdentifier: String? = nil,
      rate: Double = TTSUtterance.normalRate,
      pitch: Double = TTSUtterance.normalPitch,
      spokenAt: Date? = nil
    ) async -> V3TTSFlowOutcome {
      generation &+= 1
      let current = generation
      lastHistoryResult = nil
      lastHistoryError = nil

      do {
        try TTSUtterance(text: text, language: language, rate: rate, pitch: pitch).validate()
      } catch {
        apply(.failed(error))
        return .failed(error)
      }

      let availability = await voiceCatalog.availability(
        for: language, preferredIdentifier: preferredVoiceIdentifier)
      guard current == generation else {
        return .cancelled
      }
      lastVoiceAvailability = availability
      guard let voice = availability.voice else {
        displayedText = text
        displayedLanguage = language
        canReplay = false
        apply(.failed(.voiceUnavailable))
        return .failed(.voiceUnavailable)
      }

      let utterance = TTSUtterance(
        text: text,
        language: language,
        voice: voice,
        rate: rate,
        pitch: pitch
      )
      displayedText = text
      displayedLanguage = language
      canReplay = true

      let timestamp = spokenAt ?? now()
      do {
        let result = try await historyRecording.recordPhraseSpeak(
          selectedText: text,
          language: language,
          spokenAt: timestamp
        )
        guard current == generation else {
          return .cancelled
        }
        lastHistoryResult = result
      } catch {
        guard current == generation else {
          return .cancelled
        }
        lastHistoryError = error
      }

      guard current == generation else {
        return .cancelled
      }
      apply(.speaking)
      do {
        try await ttsService.speak(utterance)
      } catch {
        guard current == generation else {
          return .cancelled
        }
        await reconcile(keeping: error)
        return .failed(error)
      }

      guard current == generation else {
        return .cancelled
      }
      if Task.isCancelled {
        apply(.idle)
        return .cancelled
      }
      await reconcile()
      return .completed
    }

    /// Stops playback, keeps the text and replay target, and returns to idle.
    public func stop() async {
      generation &+= 1
      let current = generation
      apply(.idle)
      await ttsService.stop()
      guard current == generation else {
        return
      }
      await reconcile()
    }

    /// Speaks the last accepted utterance again without adding a history entry.
    @discardableResult
    public func replay() async -> V3TTSFlowOutcome {
      generation &+= 1
      let current = generation
      guard canReplay else {
        apply(.failed(.nothingToReplay))
        return .failed(.nothingToReplay)
      }
      apply(.speaking)
      do {
        try await ttsService.replay()
      } catch {
        guard current == generation else {
          return .cancelled
        }
        if error == .nothingToReplay {
          canReplay = false
        }
        await reconcile(keeping: error)
        return .failed(error)
      }

      guard current == generation else {
        return .cancelled
      }
      if Task.isCancelled {
        apply(.idle)
        return .cancelled
      }
      await reconcile()
      return .completed
    }

    /// Retries the failed last utterance; the frozen contract keeps it as the
    /// replay target, so this is ``replay()`` with a clearer name.
    @discardableResult
    public func retry() async -> V3TTSFlowOutcome {
      await replay()
    }

    private func reconcile(keeping error: TTSError? = nil) async {
      let serviceState = await ttsService.speakingState
      if let error, serviceState.isIdle {
        apply(.failed(error))
      } else {
        apply(serviceState)
      }
    }

    private func apply(_ state: TTSSpeakingState) {
      speakingState = state
      stateChangeCount &+= 1
    }
  }
#endif
