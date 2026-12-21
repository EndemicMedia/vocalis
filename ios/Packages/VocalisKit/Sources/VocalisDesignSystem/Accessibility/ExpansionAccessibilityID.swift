import Foundation

/// Stable accessibility identifiers of the Communicate expansion screen
/// (V4-T08).
///
/// UI tests (E2E-04, E2E-04b, E2E-04c, E2E-04d) find the screen and its
/// controls through these values, so they never change after the V4 freeze of
/// this screen. Candidate identifiers carry the candidate ID (`uuidString`),
/// so a card and its actions are unique and stable across edits.
public enum ExpansionAccessibilityID {
  /// Screen container when the host does not set `screen-communicate`.
  public static let screen = "expansion-screen"

  /// Fragment input field.
  public static let input = "expansion-input"

  /// Submit action that asks for suggestions.
  public static let submit = "expansion-submit"

  /// Cancel action that stops an in-flight request.
  public static let cancel = "expansion-cancel"

  /// Retry action after a failure or an empty result.
  public static let retry = "expansion-retry"

  /// Regenerate action that asks for new candidates.
  public static let regenerate = "expansion-regenerate"

  /// The submitted fragment shown above the candidates.
  public static let fragment = "expansion-fragment"

  /// Loading state.
  public static let loading = "expansion-loading"

  /// Error banner.
  public static let error = "expansion-error"

  /// Partial-malformed notice.
  public static let partialNotice = "expansion-partial"

  /// Prompt shown before the first request.
  public static let emptyPrompt = "expansion-empty-prompt"

  /// State shown when a request returned no candidates.
  public static let emptyResult = "expansion-empty-result"

  /// Candidate list.
  public static let candidates = "expansion-candidates"

  /// Counting notice shown when only one candidate survived.
  public static let singleCandidateNotice = "expansion-single-candidate"

  /// Prefix of per-candidate identifiers.
  public static let candidatePrefix = "expansion-candidate-"

  /// Speaking status line.
  public static let speakingStatus = "expansion-speaking-status"

  /// Stop-speaking action.
  public static let stopSpeaking = "expansion-stop-speaking"

  /// Replay/retry-speaking action.
  public static let replaySpeaking = "expansion-replay-speaking"

  /// Fallback panel shown when the LLM is unavailable or a request failed.
  public static let fallback = "expansion-fallback"

  /// Manual speak action of the fallback panel.
  public static let fallbackSpeak = "expansion-fallback-speak"

  /// Save confirmation banner.
  public static let saveFeedback = "expansion-save-feedback"

  /// Dismiss action of the save confirmation.
  public static let saveFeedbackDismiss = "expansion-save-dismiss"

  /// Error banner of a failed phrase save.
  public static let saveError = "expansion-save-error"

  /// Notice of a failed history record.
  public static let historyError = "expansion-history-error"

  /// Dismiss action of the history notice.
  public static let historyErrorDismiss = "expansion-history-dismiss"

  /// Edit-before-speaking sheet.
  public static let editor = "expansion-editor"

  /// Text field of the editor.
  public static let editorText = "expansion-editor-text"

  /// Save action of the editor.
  public static let editorSave = "expansion-editor-save"

  /// Cancel action of the editor.
  public static let editorCancel = "expansion-editor-cancel"

  /// Validation error inside the editor.
  public static let editorError = "expansion-editor-error"

  /// Container of the candidate with `id`.
  public static func candidate(id: UUID) -> String {
    candidatePrefix + id.uuidString
  }

  /// Speak action of the candidate with `id`.
  public static func candidateSpeak(id: UUID) -> String {
    candidate(id: id) + "-speak"
  }

  /// Text of the candidate with `id`.
  public static func candidateText(id: UUID) -> String {
    candidate(id: id) + "-text"
  }

  /// Edit action of the candidate with `id`.
  public static func candidateEdit(id: UUID) -> String {
    candidate(id: id) + "-edit"
  }

  /// Save action of the candidate with `id`.
  public static func candidateSave(id: UUID) -> String {
    candidate(id: id) + "-save"
  }

  /// Authorship badge of the candidate with `id`.
  public static func candidateAuthorship(id: UUID) -> String {
    candidate(id: id) + "-authorship"
  }

  /// Every fixed identifier string, including the candidate prefix, for
  /// uniqueness and stability tests.
  public static var allFixed: [String] {
    [
      screen, input, submit, cancel, retry, regenerate, fragment, loading, error,
      partialNotice, emptyPrompt, emptyResult, candidates, singleCandidateNotice,
      speakingStatus, stopSpeaking, replaySpeaking, fallback, fallbackSpeak,
      saveFeedback, saveFeedbackDismiss, saveError, historyError, historyErrorDismiss,
      editor, editorText, editorSave, editorCancel, editorError, candidatePrefix,
    ]
  }
}
