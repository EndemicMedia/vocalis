#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hooks that let UI tests select the deterministic TTS
  /// fakes and script success, latency or failure scenarios (V3-T11).
  ///
  /// This mirrors ``UITestLocalDataConfiguration``: the app's test composition
  /// should build `FakeTTSVoiceCatalog` and `FakeTTSService` from this
  /// configuration so UI tests can change voices, speech duration and failure
  /// injection per launch without production environment keys. With no
  /// environment set (every unit test and normal test-mode launch) the fakes
  /// behave exactly like their defaults: all fixture voices, zero latency, no
  /// queued failures.
  ///
  /// Keys:
  /// - `VOCALIS_UITEST_TTS_VOICES`: voice fixture selection. One of `all`
  ///   (default), `englishOnly`, `portugueseOnly` or `empty`.
  /// - `VOCALIS_UITEST_TTS_SPEECH_MS`: non-negative speech duration in
  ///   milliseconds. Defaults to `0`; values that are not non-negative integers
  ///   fall back to `0`.
  /// - `VOCALIS_UITEST_TTS_SPEAK_FAILURE`: one-shot typed failure for the next
  ///   `speak(_:)`, using the frozen ``TTSError/code`` values
  ///   (`voice-unavailable`, `synthesis-failed`, `audio-unavailable`,
  ///   `empty-text`, `text-too-long`, `invalid-rate`, `invalid-pitch`,
  ///   `nothing-to-replay`).
  /// - `VOCALIS_UITEST_TTS_REPLAY_FAILURE`: one-shot typed failure for the next
  ///   `replay()`, same values.
  ///
  /// A0 must wire this in `TestComposition` (see V3-T11 handoff); no production
  /// code reads these keys.
  public struct UITestTTSConfiguration: Sendable {
    /// Voice fixture selections accepted by ``voicesKey``.
    public enum VoiceFixture: String, Sendable, CaseIterable {
      /// Every fixture voice (English and pt-BR).
      case all

      /// English voices only; resolving pt-BR yields the English fallback.
      case englishOnly

      /// pt-BR voices only; resolving English yields the pt-BR fallback.
      case portugueseOnly

      /// No installed voices; resolving any language has no fallback.
      case empty
    }

    /// Voice fixture selection key.
    public static let voicesKey = "VOCALIS_UITEST_TTS_VOICES"

    /// Speech duration in milliseconds key.
    public static let speechDurationKey = "VOCALIS_UITEST_TTS_SPEECH_MS"

    /// One-shot speak failure key.
    public static let speakFailureKey = "VOCALIS_UITEST_TTS_SPEAK_FAILURE"

    /// One-shot replay failure key.
    public static let replayFailureKey = "VOCALIS_UITEST_TTS_REPLAY_FAILURE"

    private let environment: [String: String]

    /// Creates a configuration.
    ///
    /// - Parameter environment: Launch environment to read. Defaults to the
    ///   process environment; tests pass explicit dictionaries.
    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    /// Configuration of the running process.
    public static var current: UITestTTSConfiguration {
      UITestTTSConfiguration()
    }

    /// Selected voice fixture, defaulting to ``VoiceFixture/all``.
    public var voiceFixture: VoiceFixture {
      guard let raw = environment[Self.voicesKey]?.trimmingCharacters(in: .whitespacesAndNewlines),
        let fixture = VoiceFixture(rawValue: raw)
      else {
        return .all
      }
      return fixture
    }

    /// Installed voices for the selected fixture, in deterministic order.
    public var voices: [TTSVoice] {
      switch voiceFixture {
      case .all:
        TTSFixtures.allVoices
      case .englishOnly:
        TTSFixtures.englishOnlyVoices
      case .portugueseOnly:
        TTSFixtures.portugueseOnlyVoices
      case .empty:
        TTSFixtures.emptyVoices
      }
    }

    /// Parsed non-negative speech duration in milliseconds; `0` otherwise.
    public var speechMilliseconds: Int {
      guard let raw = environment[Self.speechDurationKey],
        let value = Int(raw.trimmingCharacters(in: .whitespacesAndNewlines)),
        value >= 0
      else {
        return 0
      }
      return value
    }

    /// Speech duration for the fake service.
    public var speechDuration: Duration {
      .milliseconds(Int64(speechMilliseconds))
    }

    /// One-shot failure queued for the next `speak(_:)`, or `nil`.
    public var speakFailure: TTSError? {
      Self.error(for: environment[Self.speakFailureKey])
    }

    /// One-shot failure queued for the next `replay()`, or `nil`.
    public var replayFailure: TTSError? {
      Self.error(for: environment[Self.replayFailureKey])
    }

    /// Creates the fake voice catalog for this launch.
    public func makeVoiceCatalog() -> FakeTTSVoiceCatalog {
      FakeTTSVoiceCatalog(voices: voices)
    }

    /// Creates the fake speech service for this launch, with the configured
    /// duration and any queued one-shot failures.
    public func makeTTSService() -> FakeTTSService {
      FakeTTSService(
        speechDuration: speechDuration,
        speakFailure: speakFailure,
        replayFailure: replayFailure
      )
    }

    private static func error(for rawValue: String?) -> TTSError? {
      guard let raw = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines) else {
        return nil
      }
      switch raw {
      case TTSError.emptyText.code:
        return .emptyText
      case TTSError.textTooLong(limit: ContentLimits.maximumTextLength).code:
        return .textTooLong(limit: ContentLimits.maximumTextLength)
      case TTSError.invalidRate.code:
        return .invalidRate
      case TTSError.invalidPitch.code:
        return .invalidPitch
      case TTSError.nothingToReplay.code:
        return .nothingToReplay
      case TTSError.voiceUnavailable.code:
        return .voiceUnavailable
      case TTSError.synthesisFailed.code:
        return .synthesisFailed
      case TTSError.audioUnavailable.code:
        return .audioUnavailable
      default:
        return nil
      }
    }
  }
#endif
