import Foundation
import Observation
import VocalisContracts

/// Lifecycle of one expansion request (V4-T08).
///
/// ``idle`` is the initial state and the state after a cancellation;
/// ``expanding`` covers the in-flight request; ``ready`` means at least one
/// candidate is shown; ``empty`` means the service returned no candidate; and
/// ``failed(_:)`` carries the typed, content-free error.
public enum ExpansionState: Hashable, Sendable {
  /// Nothing requested yet, or the last request was cancelled.
  case idle

  /// A request is in flight.
  case expanding

  /// At least one candidate is available.
  case ready

  /// The request finished without a usable candidate.
  case empty

  /// The request failed with a typed error.
  case failed(ExpansionError)

  /// `true` while a request is in flight.
  public var isExpanding: Bool {
    self == .expanding
  }

  /// `true` when candidates are shown.
  public var isReady: Bool {
    self == .ready
  }

  /// The failure, when this state is ``failed(_:)``.
  public var failure: ExpansionError? {
    if case .failed(let error) = self {
      return error
    }
    return nil
  }
}

/// One open edit-before-speaking session (V4-T08).
///
/// The draft is kept separate from the candidate list until
/// ``ExpansionViewModel/commitEdit()`` validates it, so a cancelled or invalid
/// edit never changes what is shown or spoken.
public struct CandidateEditSession: Identifiable, Hashable, Sendable {
  /// Candidate being edited; its identity is kept across the edit.
  public let candidateID: UUID

  /// Current draft text, exactly as typed in the sheet.
  public var text: String

  /// The candidate ID, so a sheet can present the session with `item:`.
  public var id: UUID {
    candidateID
  }

  /// Creates a session for `candidateID` with `text`.
  public init(candidateID: UUID, text: String) {
    self.candidateID = candidateID
    self.text = text
  }
}

/// View model of the Communicate expansion screen: fragment input, candidate
/// list, select/edit/speak/save, retry/cancel and every state (V4-T08).
///
/// Depends only on the frozen ``ExpansionService``, ``CandidateSaving`` and
/// ``TTSService`` protocols and the value types from ``VocalisContracts``: no
/// MLX, Core ML, parser, SwiftData, AVFoundation or concrete adapter type
/// crosses into `VocalisFeatures` (NFR-043, NFR-044). Tests drive it with
/// `FakeExpansionService`, `FakeCandidateSaving` and `FakeTTSService` from
/// `VocalisTestSupport`.
///
/// State machine:
/// - ``submit()`` sends the fragment verbatim (never trimmed or rewritten,
///   FR-099) and moves to ``ExpansionState/expanding``. Empty or whitespace
///   input is a no-op: no request is made (FR-045).
/// - A successful request shows the ranked candidates in
///   ``ExpansionState/ready``, or ``ExpansionState/empty`` when none survived;
///   ``isPartial`` marks a partial-malformed result whose valid candidates
///   were kept.
/// - ``cancel()`` abandons the in-flight request and returns to
///   ``ExpansionState/idle`` with the fragment kept for ``retry()``. A
///   generation token makes the cancelled completion harmless (NFR-013).
/// - ``retry()`` and ``regenerate()`` request again from the same fragment,
///   never from the candidate text (FR-039).
/// - ``beginEditing(_:)``/``commitEdit()`` validate the draft before
///   replacing the candidate; an edit becomes user-authored with
///   ``Candidate/edited(to:)`` and is spoken exactly as written (FR-035,
///   FR-099).
/// - ``speak(_:)`` records the selection in history through
///   ``CandidateSaving`` and speaks it through ``TTSService``. A speech
///   generation token keeps a superseded completion from overwriting a newer
///   state (NFR-013).
/// - ``saveAsPhrase(_:)`` writes the selection to the phrase bank through
///   ``CandidateSaving`` and shows a confirmation; failures stay visible as
///   content-free ``RepositoryError`` text.
/// - ``speakTypedText()`` is the manual fallback when the LLM is unavailable:
///   the typed text becomes a user-authored candidate and is spoken without
///   any model (FR-097, NFR-012).
///
/// Errors are typed and content-free; no fragment or candidate text reaches an
/// error value (NFR-023).
@MainActor
@Observable
public final class ExpansionViewModel {
  /// Fragment-to-candidates service. Protocol only.
  public let expansionService: any ExpansionService

  /// Save wiring for history and the phrase bank. Protocol only.
  public let candidateSaving: any CandidateSaving

  /// Speech service for candidate playback. Protocol only.
  public let ttsService: any TTSService

  /// Language of the fragment and of every candidate.
  public let language: LanguageTag

  /// Optional style summary passed to the prompt builder.
  public let style: ExpansionStyle?

  /// Number of candidates to ask for, from 1 to 3.
  public let maxCandidates: Int

  /// Current text of the input field, exactly as typed.
  public var inputText = ""

  /// Fragment of the last request, kept verbatim for retry and save
  /// provenance. Never replaced by candidate text.
  public private(set) var submittedFragment: String?

  /// Lifecycle of the last request.
  public private(set) var state: ExpansionState = .idle

  /// Ranked candidates of the last successful request, including edits.
  public private(set) var candidates: [Candidate] = []

  /// `true` when the last result was partial-malformed: some model output was
  /// dropped while valid candidates were kept.
  public private(set) var isPartial = false

  /// Local model that produced the last candidates, or `nil`.
  public private(set) var modelMetadata: LLMModelMetadata?

  /// How many times ``state`` was applied, including re-applying the same
  /// value. The view announces on each change of this counter.
  public private(set) var stateChangeCount = 0

  /// Last candidate the user selected to speak.
  public private(set) var selectedCandidateID: UUID?

  /// Candidate of the newest speak or replay, kept for replay; `nil` before
  /// the first one.
  public private(set) var speakingCandidateID: UUID?

  /// Last known speech state, kept in sync with ``TTSService/speakingState``
  /// after each operation.
  public private(set) var speakingState: TTSSpeakingState = .idle

  /// Candidates already saved to the phrase bank in this session.
  public private(set) var savedCandidateIDs: Set<UUID> = []

  /// Latest phrase-save failure, or `nil`.
  public private(set) var saveError: RepositoryError?

  /// `true` while the phrase-save confirmation is shown.
  public private(set) var isShowingSaveFeedback = false

  /// Latest history-record failure, or `nil`. Speaking continues regardless.
  public private(set) var historyError: RepositoryError?

  /// Open edit session, or `nil` when the sheet is closed.
  public private(set) var editSession: CandidateEditSession?

  /// Validation error of the open edit session, or `nil`.
  public private(set) var editError: RepositoryError?

  /// Token of the newest expansion request. Only the newest request applies
  /// its result, so a cancelled or superseded completion is harmless.
  private var expansionGeneration: UInt64 = 0

  /// Token of the newest speech operation, for the same reason.
  private var speechGeneration: UInt64 = 0

  /// Creates the view model over the three frozen service protocols.
  ///
  /// - Parameters:
  ///   - expansionService: Fragment-to-candidates service.
  ///   - candidateSaving: History and phrase-bank save wiring.
  ///   - ttsService: Speech service for candidate playback.
  ///   - language: Language of the fragment and candidates.
  ///   - style: Optional style summary for the prompt builder.
  ///   - maxCandidates: Candidates to ask for, from
  ///     ``ExpansionRequest/minimumCandidates`` to
  ///     ``ExpansionRequest/maximumCandidates``.
  public init(
    expansionService: any ExpansionService,
    candidateSaving: any CandidateSaving,
    ttsService: any TTSService,
    language: LanguageTag = .english,
    style: ExpansionStyle? = nil,
    maxCandidates: Int = ExpansionRequest.maximumCandidates
  ) {
    self.expansionService = expansionService
    self.candidateSaving = candidateSaving
    self.ttsService = ttsService
    self.language = language
    self.style = style
    self.maxCandidates = maxCandidates
  }

  // MARK: Derived state

  /// Input without leading or trailing whitespace, used only to decide
  /// whether a request is possible. The request itself keeps the exact text.
  public var trimmedInput: String {
    inputText.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// Whether a request can start now: non-empty input and nothing in flight.
  public var canSubmit: Bool {
    !trimmedInput.isEmpty && !state.isExpanding
  }

  /// Whether the cancel control can stop a request.
  public var canCancel: Bool {
    state.isExpanding
  }

  /// Whether a retry can reuse the last fragment.
  public var canRetry: Bool {
    submittedFragment != nil && !state.isExpanding
  }

  /// Whether the retry control is shown: a fragment exists and no candidate is
  /// listed, which covers a failure, an empty result and a cancellation.
  public var showsRetryAction: Bool {
    canRetry && candidates.isEmpty
  }

  /// Whether new candidates can be requested while old ones are shown.
  public var canRegenerate: Bool {
    !candidates.isEmpty && submittedFragment != nil && !state.isExpanding
  }

  /// The failure to present, if the last request failed.
  public var failure: ExpansionError? {
    state.failure
  }

  /// Whether the LLM is unavailable, so the phrase-bank/manual fallback must
  /// be offered (FR-097, NFR-012).
  public var isModelUnavailable: Bool {
    state.failure == .modelUnavailable
  }

  /// Whether the manual "speak what I typed" path is offered: the request
  /// failed or came back empty and there is text to speak.
  public var showsManualFallback: Bool {
    !trimmedInput.isEmpty && (state.failure != nil || state == .empty)
  }

  /// Whether the typed words can be spoken as they are: there is text. Needs
  /// no model and no earlier request.
  public var canSpeakTypedText: Bool {
    !trimmedInput.isEmpty
  }

  /// Whether a candidate is being spoken right now.
  public var isSpeaking: Bool {
    speakingState.isSpeaking
  }

  /// Whether the stop-speaking control is usable.
  public var canStopSpeaking: Bool {
    speakingState.isSpeaking || speakingState.failure != nil
  }

  /// Whether a candidate can be replayed or its speech retried.
  public var canReplaySpeaking: Bool {
    speakingCandidateID != nil
  }

  /// The candidate with `id`, or `nil` when it is no longer listed.
  public func candidate(withID id: UUID) -> Candidate? {
    candidates.first { $0.id == id }
  }

  // MARK: Expansion

  /// Requests candidates for the current input. Empty or whitespace input is
  /// a no-op (FR-045); while a request runs, this does nothing
  /// (``cancel()`` stops it).
  public func submit() async {
    guard canSubmit else { return }
    await expand(fragment: inputText)
  }

  /// Requests candidates for the last fragment again, without losing it
  /// (FR-039).
  public func retry() async {
    guard let fragment = submittedFragment, !state.isExpanding else { return }
    await expand(fragment: fragment)
  }

  /// Requests new candidates for the same fragment, replacing the shown ones.
  public func regenerate() async {
    guard let fragment = submittedFragment, !state.isExpanding else { return }
    await expand(fragment: fragment)
  }

  /// Cancels the in-flight request and returns to idle, keeping the fragment
  /// for a retry. Nothing to cancel is a no-op.
  public func cancel() async {
    guard state.isExpanding else { return }
    expansionGeneration &+= 1
    apply(.idle)
    await expansionService.cancel()
  }

  /// Sends `fragment` verbatim and applies the newest result only.
  private func expand(fragment: String) async {
    expansionGeneration &+= 1
    let generation = expansionGeneration
    submittedFragment = fragment
    candidates = []
    isPartial = false
    modelMetadata = nil
    savedCandidateIDs = []
    saveError = nil
    isShowingSaveFeedback = false
    editSession = nil
    editError = nil
    apply(.expanding)
    let request = ExpansionRequest(
      fragment: fragment,
      language: language,
      style: style,
      maxCandidates: maxCandidates
    )
    do {
      let result = try await expansionService.expand(request)
      guard generation == expansionGeneration else { return }
      // Candidates carry the model provenance the result reports, so the
      // selection recorded in history keeps it. A candidate's own metadata
      // (when the service attaches it) wins.
      candidates = result.candidates.map { candidate in
        guard candidate.modelMetadata == nil, let metadata = result.modelMetadata else {
          return candidate
        }
        var copy = candidate
        copy.modelMetadata = metadata
        return copy
      }
      isPartial = result.isPartial
      modelMetadata = result.modelMetadata
      apply(result.candidates.isEmpty ? .empty : .ready)
    } catch {
      guard generation == expansionGeneration else { return }
      apply(error == .cancelled ? .idle : .failed(error))
    }
  }

  /// Records `newState` and counts the application, so the view can announce
  /// even a repeated identical failure.
  private func apply(_ newState: ExpansionState) {
    state = newState
    stateChangeCount &+= 1
  }

  // MARK: Editing

  /// Opens the edit sheet for `candidateID`, prefilled with its current text.
  public func beginEditing(_ candidateID: UUID) {
    guard let candidate = candidate(withID: candidateID) else { return }
    editError = nil
    editSession = CandidateEditSession(candidateID: candidateID, text: candidate.text)
  }

  /// Replaces the draft of the open session.
  public func updateEditText(_ text: String) {
    editSession?.text = text
  }

  /// Closes the edit sheet and drops the draft.
  public func cancelEditing() {
    editSession = nil
    editError = nil
  }

  /// Validates the draft and replaces the candidate with it.
  ///
  /// An unchanged draft just closes the sheet. An invalid draft (empty,
  /// whitespace-only or too long) keeps the sheet open with ``editError`` and
  /// leaves the candidate untouched. A valid edit keeps the identity and
  /// model metadata, is marked edited and user-authored, and clears the stale
  /// guardrail verdict (FR-035, FR-099).
  public func commitEdit() {
    guard let session = editSession else { return }
    guard let candidate = candidate(withID: session.candidateID) else {
      cancelEditing()
      return
    }
    guard session.text != candidate.text else {
      cancelEditing()
      return
    }
    let edited = candidate.edited(to: session.text)
    do {
      try edited.validate()
    } catch {
      editError = error
      return
    }
    replace(edited)
    cancelEditing()
  }

  /// Replaces the listed candidate that has the same ID.
  ///
  /// The saved marker is dropped: the phrase bank holds the old text, so the
  /// edited candidate can be saved again.
  private func replace(_ candidate: Candidate) {
    guard let index = candidates.firstIndex(where: { $0.id == candidate.id }) else { return }
    candidates[index] = candidate
    savedCandidateIDs.remove(candidate.id)
  }

  // MARK: Speaking

  /// Speaks the candidate with `candidateID`, recording it in history first.
  ///
  /// A newer speak or stop supersedes an older one; the older completion is
  /// ignored (NFR-013). A speech failure keeps the candidate listed and its
  /// text readable.
  public func speak(_ candidateID: UUID) async {
    guard let candidate = candidate(withID: candidateID) else { return }
    await speak(candidate, historyInput: sourceText(of: candidate))
  }

  /// Speaks `candidate` and records `historyInput` as the fragment it came
  /// from. Manual user-authored text passes its own text, because it expands
  /// nothing.
  private func speak(_ candidate: Candidate, historyInput: String) async {
    speechGeneration &+= 1
    let generation = speechGeneration
    selectedCandidateID = candidate.id
    speakingCandidateID = candidate.id
    await recordHistory(for: candidate, inputText: historyInput)
    guard generation == speechGeneration else { return }
    speakingState = .speaking
    do {
      try await ttsService.speak(
        TTSUtterance(text: candidate.text, language: language))
      guard generation == speechGeneration else { return }
      speakingState = await ttsService.speakingState
    } catch {
      guard generation == speechGeneration else { return }
      speakingState = .failed(error)
    }
  }

  /// Stops playback and returns to idle, keeping the last candidate as the
  /// replay target.
  public func stopSpeaking() async {
    speechGeneration &+= 1
    speakingState = .idle
    await ttsService.stop()
  }

  /// Stops speech because the screen is going away, also a speech that is
  /// still being started. A shown speech failure stays.
  public func leaveScreen() async {
    guard speakingState.failure == nil else { return }
    await stopSpeaking()
  }

  /// Speaks the last candidate again with the same text and language.
  public func replaySpeech() async {
    guard speakingCandidateID != nil else { return }
    speechGeneration &+= 1
    let generation = speechGeneration
    speakingState = .speaking
    do {
      try await ttsService.replay()
      guard generation == speechGeneration else { return }
      speakingState = await ttsService.speakingState
    } catch {
      guard generation == speechGeneration else { return }
      speakingState = .failed(error)
    }
  }

  /// Retries speech after a failure. Same as ``replaySpeech()`` because a
  /// failed utterance stays the replay target.
  public func retrySpeaking() async {
    await replaySpeech()
  }

  /// Speaks the typed text without any model, as a user-authored candidate.
  ///
  /// Offered whenever there is text, and the manual fallback of FR-097. The
  /// text becomes a candidate so it can also be copied, edited and saved.
  /// While a request runs it is only spoken, so the request and its loading
  /// state are left alone.
  public func speakTypedText() async {
    guard !trimmedInput.isEmpty else { return }
    let manual = Candidate(text: inputText, isUserAuthored: true)
    if let existing = candidates.first(where: { $0.isUserAuthored && $0.text == manual.text }) {
      await speak(existing, historyInput: existing.text)
      return
    }
    if state.isExpanding {
      await speak(manual, historyInput: manual.text)
      return
    }
    candidates.append(manual)
    isPartial = false
    // Only a failed or empty result changes; speaking before any request
    // announces nothing over the speech.
    if state.failure != nil || state == .empty {
      apply(.ready)
    }
    await speak(manual, historyInput: manual.text)
  }

  /// Records `candidate` in history through the save seam. A failure is kept
  /// in ``historyError`` and never blocks speaking.
  private func recordHistory(for candidate: Candidate, inputText: String) async {
    do {
      _ = try await candidateSaving.recordInHistory(
        selection(for: candidate, inputText: inputText))
      historyError = nil
    } catch {
      historyError = error
    }
  }

  /// Clears the history notice.
  public func dismissHistoryError() {
    historyError = nil
  }

  // MARK: Saving

  /// Saves the candidate with `candidateID` to the phrase bank.
  ///
  /// Success shows the confirmation and marks the card; a failure keeps the
  /// content-free ``RepositoryError`` visible.
  public func saveAsPhrase(_ candidateID: UUID) async {
    guard let candidate = candidate(withID: candidateID) else { return }
    do {
      _ = try await candidateSaving.saveAsPhrase(selection(for: candidate))
      savedCandidateIDs.insert(candidateID)
      saveError = nil
      isShowingSaveFeedback = true
    } catch {
      saveError = error
      isShowingSaveFeedback = false
    }
  }

  /// Hides the save confirmation or error.
  public func dismissSaveFeedback() {
    isShowingSaveFeedback = false
    saveError = nil
  }

  /// What `candidate` came from: typed words spoken as they are come from
  /// themselves, everything else from the submitted fragment.
  private func sourceText(of candidate: Candidate) -> String {
    if candidate.isUserAuthored && !candidate.isEdited {
      return candidate.text
    }
    return submittedFragment ?? candidate.text
  }

  /// The contract value for one save or history call. The fragment is the
  /// submitted one, never candidate text, and the timestamp is the moment of
  /// the action. `inputText` overrides the fragment for the manual path, where
  /// the spoken text is the input.
  private func selection(
    for candidate: Candidate,
    inputText: String? = nil,
    at date: Date = Date()
  ) -> CandidateSelection {
    CandidateSelection(
      candidate: candidate,
      inputText: inputText ?? sourceText(of: candidate),
      language: language,
      styleName: style?.name,
      spokenAt: date
    )
  }
}
