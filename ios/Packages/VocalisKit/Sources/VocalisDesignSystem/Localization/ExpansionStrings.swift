import Foundation
import VocalisContracts

/// Localized strings of the Communicate expansion screen and its candidate
/// cards (V4-T08).
///
/// Wraps ``ShellStrings`` so the screen reads the same string table as the
/// shell. Keys follow `expansion.<area>.<name>[.<part>]` and are listed in
/// ``ExpansionStringKey/all``; ``ShellStringKey/all`` includes them, so the
/// key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
///
/// Error text comes from ``ExpansionError``, ``RepositoryError`` and
/// ``TTSError`` values only. It never includes fragment or candidate content,
/// so it is safe to show and to log (NFR-023).
public struct ExpansionStrings: Sendable {
  private let shell: ShellStrings
  private let output: OutputCardStrings

  /// Creates a string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
    self.output = OutputCardStrings(shell: shell)
  }

  /// Creates a string source for `localeIdentifier`, for example `pt-BR`.
  /// `nil` follows the system's preferred languages.
  public init(localeIdentifier: String?) {
    self.init(shell: ShellStrings(localeIdentifier: localeIdentifier))
  }

  /// Text for `key` through the shell string table.
  public func string(_ key: String) -> String {
    shell.string(key)
  }

  /// Whether the selected locale has a translation for `key`.
  public func hasTranslation(for key: String) -> Bool {
    shell.hasTranslation(for: key)
  }

  // MARK: Title and input

  /// Title of the expansion screen.
  public var title: String { string(ExpansionStringKey.title) }

  /// Label of the fragment input field.
  public var inputLabel: String { string(ExpansionStringKey.inputLabel) }

  /// Hint of the fragment input field.
  public var inputHint: String { string(ExpansionStringKey.inputHint) }

  /// Label of the submit action.
  public var submitAction: String { string(ExpansionStringKey.submitAction) }

  /// Hint of the submit action.
  public var submitHint: String { string(ExpansionStringKey.submitHint) }

  /// Label of the cancel action that stops generation.
  public var cancelAction: String { string(ExpansionStringKey.cancelAction) }

  /// Hint of the cancel action.
  public var cancelHint: String { string(ExpansionStringKey.cancelHint) }

  /// Label of the retry action after a failure or an empty result.
  public var retryAction: String { string(ExpansionStringKey.retryAction) }

  /// Hint of the retry action.
  public var retryHint: String { string(ExpansionStringKey.retryHint) }

  /// Label of the regenerate action that asks for new candidates.
  public var regenerateAction: String { string(ExpansionStringKey.regenerateAction) }

  /// Hint of the regenerate action.
  public var regenerateHint: String { string(ExpansionStringKey.regenerateHint) }

  /// Label of the submitted fragment shown above the candidates.
  public var fragmentLabel: String { string(ExpansionStringKey.fragmentLabel) }

  // MARK: Candidates

  /// Label of the candidate list.
  public var candidatesLabel: String { string(ExpansionStringKey.candidatesLabel) }

  /// Count text for `count` candidates.
  public func candidateCount(_ count: Int) -> String {
    if count == 1 {
      return string(ExpansionStringKey.candidatesCountOne)
    }
    return String(format: string(ExpansionStringKey.candidatesCountOther), count)
  }

  /// Notice shown when only one candidate survived.
  public var singleCandidateNotice: String { string(ExpansionStringKey.candidatesSingleNotice) }

  /// Authorship label of `candidate`: AI-generated or user-authored.
  public func authorshipLabel(for candidate: Candidate) -> String {
    candidate.isUserAuthored
      ? string(ExpansionStringKey.authorshipEdited)
      : string(ExpansionStringKey.authorshipGenerated)
  }

  /// SF Symbol that pairs with ``authorshipLabel(for:)``. The icon is always
  /// accompanied by the label, never a color-only distinction (FR-096,
  /// NFR-054).
  public func authorshipSymbolName(for candidate: Candidate) -> String {
    candidate.isUserAuthored ? "pencil" : "sparkles"
  }

  /// Label of the speak action of one candidate.
  public var speakAction: String { string(ExpansionStringKey.candidateSpeak) }

  /// Hint of the speak action of one candidate.
  public var speakHint: String { string(ExpansionStringKey.candidateSpeakHint) }

  /// Label of the edit action of one candidate.
  public var editAction: String { string(ExpansionStringKey.candidateEdit) }

  /// Hint of the edit action of one candidate.
  public var editHint: String { string(ExpansionStringKey.candidateEditHint) }

  /// Label of the save-to-phrase-bank action of one candidate.
  public var saveAction: String { string(ExpansionStringKey.candidateSave) }

  /// Hint of the save-to-phrase-bank action of one candidate.
  public var saveHint: String { string(ExpansionStringKey.candidateSaveHint) }

  /// Short "saved" marker on a candidate already saved to the phrase bank.
  public var savedLabel: String { string(ExpansionStringKey.candidateSaved) }

  // MARK: States

  /// Loading text while candidates are generated.
  public var loadingText: String { string(ExpansionStringKey.loading) }

  /// Title before the first request.
  public var emptyPromptTitle: String { string(ExpansionStringKey.emptyPromptTitle) }

  /// Body before the first request.
  public var emptyPromptBody: String { string(ExpansionStringKey.emptyPromptBody) }

  /// Title when a request returned no candidates.
  public var emptyResultTitle: String { string(ExpansionStringKey.emptyResultTitle) }

  /// Body when a request returned no candidates.
  public var emptyResultBody: String { string(ExpansionStringKey.emptyResultBody) }

  /// Notice when the result was partial: some output was malformed and left
  /// out while valid candidates were kept.
  public var partialNotice: String { string(ExpansionStringKey.partialNotice) }

  /// Label of the error banner.
  public var errorLabel: String { string(ExpansionStringKey.errorLabel) }

  // MARK: Speaking

  /// Status text while a candidate is spoken.
  public var speakingLabel: String { string(ExpansionStringKey.speakingLabel) }

  /// Label of the stop-speaking action.
  public var stopSpeakingAction: String { string(ExpansionStringKey.speakingStop) }

  /// Hint of the stop-speaking action.
  public var stopSpeakingHint: String { string(ExpansionStringKey.speakingStopHint) }

  /// Label of the replay action after speaking succeeded.
  public var replaySpeakingAction: String { string(ExpansionStringKey.speakingReplay) }

  /// Hint of the replay action.
  public var replaySpeakingHint: String { string(ExpansionStringKey.speakingReplayHint) }

  /// Label of the replay action after speech failed: the same action retries.
  public var retrySpeakingAction: String { string(ExpansionStringKey.speakingRetry) }

  /// Hint of the replay action after speech failed.
  public var retrySpeakingHint: String { string(ExpansionStringKey.speakingRetryHint) }

  /// Label of the replay control for `state`: retry after a failure, replay
  /// otherwise.
  public func replayAction(for state: TTSSpeakingState) -> String {
    state.failure == nil ? replaySpeakingAction : retrySpeakingAction
  }

  /// Hint of the replay control for `state`.
  public func replayHint(for state: TTSSpeakingState) -> String {
    state.failure == nil ? replaySpeakingHint : retrySpeakingHint
  }

  // MARK: Save feedback

  /// Confirmation after a candidate was saved to the phrase bank.
  public var saveSavedText: String { string(ExpansionStringKey.saveSaved) }

  /// Label of the dismiss action of a feedback banner.
  public var dismissAction: String { string(ExpansionStringKey.saveDismiss) }

  /// Hint of the dismiss action of a feedback banner.
  public var dismissHint: String { string(ExpansionStringKey.saveDismissHint) }

  // MARK: Editor

  /// Title of the edit-before-speaking sheet.
  public var editorTitle: String { string(ExpansionStringKey.editorTitle) }

  /// Label of the editor text field.
  public var editorLabel: String { string(ExpansionStringKey.editorLabel) }

  /// Hint of the editor text field.
  public var editorHint: String { string(ExpansionStringKey.editorHint) }

  /// Label of the editor save action.
  public var editorSaveAction: String { string(ExpansionStringKey.editorSave) }

  /// Label of the editor cancel action.
  public var editorCancelAction: String { string(ExpansionStringKey.editorCancel) }

  // MARK: Fallback and history

  /// Title of the fallback panel when the LLM is unavailable.
  public var fallbackTitle: String { string(ExpansionStringKey.fallbackTitle) }

  /// Body of the fallback panel.
  public var fallbackBody: String { string(ExpansionStringKey.fallbackBody) }

  /// Line pointing at the still-usable phrase bank.
  public var fallbackPhraseBank: String { string(ExpansionStringKey.fallbackPhraseBank) }

  /// Label of the manual speak action that bypasses the LLM.
  public var fallbackSpeakAction: String { string(ExpansionStringKey.fallbackSpeak) }

  /// Hint of the manual speak action.
  public var fallbackSpeakHint: String { string(ExpansionStringKey.fallbackSpeakHint) }

  /// Notice when a spoken candidate could not be recorded in history.
  public var historyErrorText: String { string(ExpansionStringKey.historyError) }

  // MARK: Errors

  /// Content-free text for an expansion error. No fragment or candidate text
  /// is included (NFR-023).
  public func errorText(for error: ExpansionError) -> String {
    switch error {
    case .emptyInput:
      return string(ExpansionStringKey.errorEmptyInput)
    case .inputTooLong:
      return string(ExpansionStringKey.errorInputTooLong)
    case .invalidConfiguration:
      return string(ExpansionStringKey.errorInvalidConfiguration)
    case .cancelled:
      return string(ExpansionStringKey.errorCancelled)
    case .timedOut:
      return string(ExpansionStringKey.errorTimedOut)
    case .modelUnavailable:
      return string(ExpansionStringKey.errorModelUnavailable)
    case .generationFailed:
      return string(ExpansionStringKey.errorGenerationFailed)
    case .malformedOutput:
      return string(ExpansionStringKey.errorMalformedOutput)
    case .noCandidates:
      return string(ExpansionStringKey.errorNoCandidates)
    case .guardrailRejected:
      return string(ExpansionStringKey.errorGuardrailRejected)
    }
  }

  /// Content-free text for a repository error from saving or history.
  public func repositoryErrorText(for error: RepositoryError) -> String {
    switch error {
    case .emptyText:
      return string(ExpansionStringKey.repositoryErrorEmptyText)
    case .textTooLong:
      return string(ExpansionStringKey.repositoryErrorTextTooLong)
    case .emptyTag:
      return string(ExpansionStringKey.repositoryErrorEmptyTag)
    case .notFound:
      return string(ExpansionStringKey.repositoryErrorNotFound)
    case .undoUnavailable:
      return string(ExpansionStringKey.repositoryErrorUndoUnavailable)
    case .schemaTooNew:
      return string(ExpansionStringKey.repositoryErrorSchemaTooNew)
    case .migrationFailed:
      return string(ExpansionStringKey.repositoryErrorMigrationFailed)
    case .storeCorrupted:
      return string(ExpansionStringKey.repositoryErrorStoreCorrupted)
    case .storageFailure:
      return string(ExpansionStringKey.repositoryErrorStorageFailure)
    }
  }

  /// Content-free text for a speech error, shared with the output card.
  public func ttsErrorText(for error: TTSError) -> String {
    output.errorText(for: error)
  }
}

/// Keys of the expansion string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell key-coverage test enforces that.
public enum ExpansionStringKey {
  /// Screen title.
  public static let title = "expansion.title"
  /// Fragment input label.
  public static let inputLabel = "expansion.input.label"
  /// Fragment input hint.
  public static let inputHint = "expansion.input.hint"
  /// Submit action.
  public static let submitAction = "expansion.submit.action"
  /// Submit hint.
  public static let submitHint = "expansion.submit.hint"
  /// Cancel action.
  public static let cancelAction = "expansion.cancel.action"
  /// Cancel hint.
  public static let cancelHint = "expansion.cancel.hint"
  /// Retry action.
  public static let retryAction = "expansion.retry.action"
  /// Retry hint.
  public static let retryHint = "expansion.retry.hint"
  /// Regenerate action.
  public static let regenerateAction = "expansion.regenerate.action"
  /// Regenerate hint.
  public static let regenerateHint = "expansion.regenerate.hint"
  /// Submitted fragment label.
  public static let fragmentLabel = "expansion.fragment.label"
  /// Candidate list label.
  public static let candidatesLabel = "expansion.candidates.label"
  /// Count text for one candidate.
  public static let candidatesCountOne = "expansion.candidates.count.one"
  /// Count text for several candidates.
  public static let candidatesCountOther = "expansion.candidates.count.other"
  /// Notice when only one candidate survived.
  public static let candidatesSingleNotice = "expansion.candidates.single.notice"
  /// AI-generated authorship label.
  public static let authorshipGenerated = "expansion.authorship.generated"
  /// User-authored authorship label.
  public static let authorshipEdited = "expansion.authorship.edited"
  /// Speak action of a candidate.
  public static let candidateSpeak = "expansion.candidate.speak"
  /// Speak hint of a candidate.
  public static let candidateSpeakHint = "expansion.candidate.speak.hint"
  /// Edit action of a candidate.
  public static let candidateEdit = "expansion.candidate.edit"
  /// Edit hint of a candidate.
  public static let candidateEditHint = "expansion.candidate.edit.hint"
  /// Save action of a candidate.
  public static let candidateSave = "expansion.candidate.save"
  /// Save hint of a candidate.
  public static let candidateSaveHint = "expansion.candidate.save.hint"
  /// Saved marker of a candidate.
  public static let candidateSaved = "expansion.candidate.saved"
  /// Loading text.
  public static let loading = "expansion.loading"
  /// Empty prompt title.
  public static let emptyPromptTitle = "expansion.empty.prompt.title"
  /// Empty prompt body.
  public static let emptyPromptBody = "expansion.empty.prompt.body"
  /// Empty result title.
  public static let emptyResultTitle = "expansion.empty.result.title"
  /// Empty result body.
  public static let emptyResultBody = "expansion.empty.result.body"
  /// Partial result notice.
  public static let partialNotice = "expansion.partial.notice"
  /// Error banner label.
  public static let errorLabel = "expansion.error.label"
  /// Speaking status.
  public static let speakingLabel = "expansion.speaking.label"
  /// Stop action.
  public static let speakingStop = "expansion.speaking.stop"
  /// Stop hint.
  public static let speakingStopHint = "expansion.speaking.stop.hint"
  /// Replay action.
  public static let speakingReplay = "expansion.speaking.replay"
  /// Replay hint.
  public static let speakingReplayHint = "expansion.speaking.replay.hint"
  /// Retry-speaking action.
  public static let speakingRetry = "expansion.speaking.retry"
  /// Retry-speaking hint.
  public static let speakingRetryHint = "expansion.speaking.retry.hint"
  /// Saved feedback.
  public static let saveSaved = "expansion.save.saved"
  /// Dismiss action.
  public static let saveDismiss = "expansion.save.dismiss"
  /// Dismiss hint.
  public static let saveDismissHint = "expansion.save.dismiss.hint"
  /// Editor title.
  public static let editorTitle = "expansion.editor.title"
  /// Editor field label.
  public static let editorLabel = "expansion.editor.label"
  /// Editor field hint.
  public static let editorHint = "expansion.editor.hint"
  /// Editor save action.
  public static let editorSave = "expansion.editor.save"
  /// Editor cancel action.
  public static let editorCancel = "expansion.editor.cancel"
  /// Fallback title.
  public static let fallbackTitle = "expansion.fallback.title"
  /// Fallback body.
  public static let fallbackBody = "expansion.fallback.body"
  /// Fallback phrase-bank line.
  public static let fallbackPhraseBank = "expansion.fallback.phraseBank"
  /// Manual speak action.
  public static let fallbackSpeak = "expansion.fallback.speak"
  /// Manual speak hint.
  public static let fallbackSpeakHint = "expansion.fallback.speak.hint"
  /// History error notice.
  public static let historyError = "expansion.history.error"
  /// Error text for empty input.
  public static let errorEmptyInput = "expansion.error.emptyInput"
  /// Error text for too-long input.
  public static let errorInputTooLong = "expansion.error.inputTooLong"
  /// Error text for invalid configuration.
  public static let errorInvalidConfiguration = "expansion.error.invalidConfiguration"
  /// Error text for cancellation.
  public static let errorCancelled = "expansion.error.cancelled"
  /// Error text for a timeout.
  public static let errorTimedOut = "expansion.error.timedOut"
  /// Error text for an unavailable model.
  public static let errorModelUnavailable = "expansion.error.modelUnavailable"
  /// Error text for a generation failure.
  public static let errorGenerationFailed = "expansion.error.generationFailed"
  /// Error text for malformed output.
  public static let errorMalformedOutput = "expansion.error.malformedOutput"
  /// Error text for no candidates.
  public static let errorNoCandidates = "expansion.error.noCandidates"
  /// Error text for a guardrail rejection.
  public static let errorGuardrailRejected = "expansion.error.guardrailRejected"
  /// Repository error for empty text.
  public static let repositoryErrorEmptyText = "expansion.repositoryError.emptyText"
  /// Repository error for too-long text.
  public static let repositoryErrorTextTooLong = "expansion.repositoryError.textTooLong"
  /// Repository error for an empty tag.
  public static let repositoryErrorEmptyTag = "expansion.repositoryError.emptyTag"
  /// Repository error for a missing item.
  public static let repositoryErrorNotFound = "expansion.repositoryError.notFound"
  /// Repository error for an unavailable undo.
  public static let repositoryErrorUndoUnavailable = "expansion.repositoryError.undoUnavailable"
  /// Repository error for a newer schema.
  public static let repositoryErrorSchemaTooNew = "expansion.repositoryError.schemaTooNew"
  /// Repository error for a failed migration.
  public static let repositoryErrorMigrationFailed = "expansion.repositoryError.migrationFailed"
  /// Repository error for a corrupted store.
  public static let repositoryErrorStoreCorrupted =
    "expansion.repositoryError.storeCorrupted"
  /// Repository error for a storage failure.
  public static let repositoryErrorStorageFailure =
    "expansion.repositoryError.storageFailure"

  /// Every expansion key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      title, inputLabel, inputHint, submitAction, submitHint, cancelAction, cancelHint,
      retryAction, retryHint, regenerateAction, regenerateHint, fragmentLabel,
      candidatesLabel, candidatesCountOne, candidatesCountOther, candidatesSingleNotice,
      authorshipGenerated, authorshipEdited, candidateSpeak, candidateSpeakHint,
      candidateEdit, candidateEditHint, candidateSave, candidateSaveHint, candidateSaved,
      loading, emptyPromptTitle, emptyPromptBody, emptyResultTitle, emptyResultBody,
      partialNotice, errorLabel, speakingLabel, speakingStop, speakingStopHint,
      speakingReplay, speakingReplayHint, speakingRetry, speakingRetryHint,
      saveSaved, saveDismiss, saveDismissHint, editorTitle, editorLabel, editorHint,
      editorSave, editorCancel, fallbackTitle, fallbackBody, fallbackPhraseBank,
      fallbackSpeak, fallbackSpeakHint, historyError,
      errorEmptyInput, errorInputTooLong, errorInvalidConfiguration, errorCancelled,
      errorTimedOut, errorModelUnavailable, errorGenerationFailed, errorMalformedOutput,
      errorNoCandidates, errorGuardrailRejected,
      repositoryErrorEmptyText, repositoryErrorTextTooLong, repositoryErrorEmptyTag,
      repositoryErrorNotFound, repositoryErrorUndoUnavailable, repositoryErrorSchemaTooNew,
      repositoryErrorMigrationFailed, repositoryErrorStoreCorrupted,
      repositoryErrorStorageFailure,
    ]
  }
}
