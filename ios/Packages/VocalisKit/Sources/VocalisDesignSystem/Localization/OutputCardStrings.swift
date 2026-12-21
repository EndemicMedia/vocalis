import Foundation
import VocalisContracts

/// Localized strings of the output card (V3-T04).
///
/// Wraps ``ShellStrings`` so the output card reads the same string table as
/// the shell. Keys follow `output.<area>.<name>[.<part>]` and are listed in
/// ``OutputCardStringKey/all``; ``ShellStringKey/all`` includes them, so the
/// key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
///
/// Status and error text comes from ``TTSSpeakingState`` and ``TTSError``
/// values only. Error text never includes utterance content, so it is safe to
/// show and to log (NFR-023, NFR-034).
public struct OutputCardStrings: Sendable {
  private let shell: ShellStrings

  /// Creates an output card string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  /// Creates an output card string source for `localeIdentifier`, for
  /// example `pt-BR`. `nil` follows the system's preferred languages.
  public init(localeIdentifier: String?) {
    self.shell = ShellStrings(localeIdentifier: localeIdentifier)
  }

  /// Text for `key` through the shell string table.
  public func string(_ key: String) -> String {
    shell.string(key)
  }

  /// Whether the selected locale has a translation for `key`.
  public func hasTranslation(for key: String) -> Bool {
    shell.hasTranslation(for: key)
  }

  // MARK: Card and status

  /// Title of the card.
  public var title: String { string(OutputCardStringKey.title) }

  /// Accessibility label of the whole card.
  public var cardLabel: String { string(OutputCardStringKey.cardLabel) }

  /// Prompt shown before anything was spoken.
  public var emptyPrompt: String { string(OutputCardStringKey.emptyPrompt) }

  /// Status text while nothing plays and nothing was spoken yet.
  public var readyStatus: String { string(OutputCardStringKey.statusReady) }

  /// Status text while playback is in progress.
  public var speakingStatus: String { string(OutputCardStringKey.statusSpeaking) }

  /// Status text while nothing plays and the last text stays on the card.
  public var pausedStatus: String { string(OutputCardStringKey.statusPaused) }

  /// Status text after a failed attempt.
  public var failedStatus: String { string(OutputCardStringKey.statusFailed) }

  /// Status text for `state`. `hasText` distinguishes the paused state (text
  /// kept on the card) from the initial ready state.
  public func statusText(for state: TTSSpeakingState, hasText: Bool) -> String {
    switch state {
    case .speaking:
      return speakingStatus
    case .failed:
      return failedStatus
    case .idle:
      return hasText ? pausedStatus : readyStatus
    }
  }

  /// SF Symbol name that pairs with ``statusText(for:hasText:)``. The icon is
  /// always accompanied by the text, never a color-only status (FR-096).
  public func statusSymbolName(for state: TTSSpeakingState, hasText: Bool) -> String {
    switch state {
    case .speaking:
      return "speaker.wave.2.fill"
    case .failed:
      return "exclamationmark.triangle.fill"
    case .idle:
      return hasText ? "pause.circle.fill" : "text.bubble"
    }
  }

  /// VoiceOver announcement for `state`, or `nil` when there is nothing to
  /// announce (the initial idle state without text).
  ///
  /// Paused is announced too, so a stop or a finished playback is not silent
  /// for VoiceOver users (NFR-034). A failure reads the status plus its
  /// content-free error text.
  public func announcement(for state: TTSSpeakingState, hasText: Bool) -> String? {
    if let error = state.failure {
      return "\(failedStatus). \(errorText(for: error))"
    }
    if state.isSpeaking {
      return speakingStatus
    }
    return hasText ? pausedStatus : nil
  }

  // MARK: Controls

  /// Label of the stop control.
  public var stopAction: String { string(OutputCardStringKey.stopAction) }

  /// Hint of the stop control.
  public var stopHint: String { string(OutputCardStringKey.stopHint) }

  /// Label of the replay control when the last attempt succeeded.
  public var replayAction: String { string(OutputCardStringKey.replayAction) }

  /// Hint of the replay control when the last attempt succeeded.
  public var replayHint: String { string(OutputCardStringKey.replayHint) }

  /// Label of the replay control after a failure: the same action retries.
  public var retryAction: String { string(OutputCardStringKey.retryAction) }

  /// Hint of the replay control after a failure.
  public var retryHint: String { string(OutputCardStringKey.retryHint) }

  /// Label of the replay control for `state`: retry after a failure, replay
  /// otherwise.
  public func replayAction(for state: TTSSpeakingState) -> String {
    state.failure == nil ? replayAction : retryAction
  }

  /// Hint of the replay control for `state`.
  public func replayHint(for state: TTSSpeakingState) -> String {
    state.failure == nil ? replayHint : retryHint
  }

  // MARK: Errors

  /// Content-free text for a TTS error. No utterance text is included, so
  /// the text is safe to show and to log (NFR-023).
  public func errorText(for error: TTSError) -> String {
    switch error {
    case .emptyText:
      return string(OutputCardStringKey.errorEmptyText)
    case .textTooLong:
      return string(OutputCardStringKey.errorTextTooLong)
    case .invalidRate:
      return string(OutputCardStringKey.errorInvalidRate)
    case .invalidPitch:
      return string(OutputCardStringKey.errorInvalidPitch)
    case .nothingToReplay:
      return string(OutputCardStringKey.errorNothingToReplay)
    case .voiceUnavailable:
      return string(OutputCardStringKey.errorVoiceUnavailable)
    case .synthesisFailed:
      return string(OutputCardStringKey.errorSynthesisFailed)
    case .audioUnavailable:
      return string(OutputCardStringKey.errorAudioUnavailable)
    }
  }
}

/// Keys of the output card string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell key-coverage test enforces that.
public enum OutputCardStringKey {
  /// Card title.
  public static let title = "output.title"
  /// Accessibility label of the card.
  public static let cardLabel = "output.card.label"
  /// Prompt before anything was spoken.
  public static let emptyPrompt = "output.empty.prompt"
  /// Status while nothing was spoken yet.
  public static let statusReady = "output.status.ready"
  /// Status while speaking.
  public static let statusSpeaking = "output.status.speaking"
  /// Status while paused with the last text on the card.
  public static let statusPaused = "output.status.paused"
  /// Status after a failure.
  public static let statusFailed = "output.status.failed"
  /// Stop control label.
  public static let stopAction = "output.stop.action"
  /// Stop control hint.
  public static let stopHint = "output.stop.hint"
  /// Replay control label.
  public static let replayAction = "output.replay.action"
  /// Replay control hint.
  public static let replayHint = "output.replay.hint"
  /// Replay control label after a failure.
  public static let retryAction = "output.retry.action"
  /// Replay control hint after a failure.
  public static let retryHint = "output.retry.hint"
  /// Error for empty text.
  public static let errorEmptyText = "output.error.emptyText"
  /// Error for text that is too long.
  public static let errorTextTooLong = "output.error.textTooLong"
  /// Error for an invalid speech rate.
  public static let errorInvalidRate = "output.error.invalidRate"
  /// Error for an invalid pitch.
  public static let errorInvalidPitch = "output.error.invalidPitch"
  /// Error for replay without an utterance.
  public static let errorNothingToReplay = "output.error.nothingToReplay"
  /// Error for a missing offline voice.
  public static let errorVoiceUnavailable = "output.error.voiceUnavailable"
  /// Error for a synthesis failure.
  public static let errorSynthesisFailed = "output.error.synthesisFailed"
  /// Error for unavailable audio output.
  public static let errorAudioUnavailable = "output.error.audioUnavailable"

  /// Every output card key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      title, cardLabel, emptyPrompt, statusReady, statusSpeaking, statusPaused, statusFailed,
      stopAction, stopHint, replayAction, replayHint, retryAction, retryHint,
      errorEmptyText, errorTextTooLong, errorInvalidRate, errorInvalidPitch,
      errorNothingToReplay, errorVoiceUnavailable, errorSynthesisFailed, errorAudioUnavailable,
    ]
  }
}
