import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// State-transition tests of the Communicate expansion view model (V4-T08).
///
/// Every dependency is a frozen-contract fake from `VocalisTestSupport`
/// (``FakeExpansionService``, ``FakeCandidateSaving``, ``FakeTTSService``), so
/// the view model is exercised against the V4-T01 contracts only, with no
/// model, network, disk or audio access (NFR-043, NFR-044).
@Suite("ExpansionViewModel")
@MainActor
struct ExpansionViewModelTests {
  private func makeViewModel(
    language: LanguageTag = .english,
    speechDuration: Duration = .zero
  ) -> (
    ExpansionViewModel, FakeExpansionService, FakeCandidateSaving, FakeTTSService
  ) {
    let expansion = FakeExpansionService()
    let saving = FakeCandidateSaving()
    let tts = FakeTTSService(speechDuration: speechDuration)
    let viewModel = ExpansionViewModel(
      expansionService: expansion,
      candidateSaving: saving,
      ttsService: tts,
      language: language
    )
    return (viewModel, expansion, saving, tts)
  }

  private func candidate(_ text: String, userAuthored: Bool = false) -> Candidate {
    Candidate(text: text, isUserAuthored: userAuthored)
  }

  /// Yields until `condition` holds, so ordering tests need no sleeps.
  private func waitUntil(_ condition: @escaping () async -> Bool) async {
    for _ in 0..<10_000 {
      if await condition() {
        return
      }
      await Task.yield()
    }
    Issue.record("condition not met")
  }

  // MARK: Initial state

  @Test func initialStateIsIdleAndEmpty() {
    let (viewModel, _, _, _) = makeViewModel()
    #expect(viewModel.state == .idle)
    #expect(viewModel.candidates.isEmpty)
    #expect(!viewModel.isPartial)
    #expect(viewModel.submittedFragment == nil)
    #expect(!viewModel.canSubmit)
    #expect(!viewModel.canCancel)
    #expect(!viewModel.canRetry)
    #expect(!viewModel.canRegenerate)
    #expect(viewModel.editSession == nil)
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.savedCandidateIDs.isEmpty)
  }

  // MARK: Submit

  @Test func emptyAndWhitespaceInputAreNoOps() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await viewModel.submit()
    viewModel.inputText = "   \n"
    await viewModel.submit()
    #expect(await expansion.requests.isEmpty)
    #expect(viewModel.state == .idle)
    #expect(viewModel.submittedFragment == nil)
    #expect(viewModel.stateChangeCount == 0)
  }

  @Test func submitShowsCandidatesAndKeepsFragmentVerbatim() async {
    let (viewModel, expansion, _, _) = makeViewModel(language: .brazilianPortuguese)
    let first = candidate("Olá, como você está?")
    let second = candidate("Oi, tudo bem?")
    await expansion.enqueue(.candidates([first, second]))

    viewModel.inputText = "  ola  "
    await viewModel.submit()

    #expect(viewModel.state == .ready)
    #expect(viewModel.candidates == [first, second])
    #expect(viewModel.submittedFragment == "  ola  ")
    #expect(!viewModel.isPartial)
    let requests = await expansion.requests
    #expect(requests.count == 1)
    #expect(requests.first?.fragment == "  ola  ")
    #expect(requests.first?.language == .brazilianPortuguese)
    #expect(requests.first?.maxCandidates == ExpansionRequest.maximumCandidates)
  }

  @Test func styleIsPassedToTheRequest() async {
    let expansion = FakeExpansionService()
    let viewModel = ExpansionViewModel(
      expansionService: expansion,
      candidateSaving: FakeCandidateSaving(),
      ttsService: FakeTTSService(),
      style: ExpansionStyle(name: "warm", summary: "Kind and short")
    )
    await expansion.enqueue(.candidates([candidate("Hi!")]))
    viewModel.inputText = "hi"
    await viewModel.submit()
    let request = await expansion.requests.first
    #expect(request?.style?.name == "warm")
    #expect(request?.style?.summary == "Kind and short")
  }

  @Test func stateIsExpandingWhileRequestRuns() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.hang)
    viewModel.inputText = "Hello"

    let task = Task { await viewModel.submit() }
    await waitUntil { await expansion.requests.count == 1 }

    #expect(viewModel.state == .expanding)
    #expect(viewModel.canCancel)
    #expect(!viewModel.canSubmit)

    await viewModel.cancel()
    await task.value
    #expect(viewModel.state == .idle)
  }

  @Test func tooLongFragmentShowsTypedError() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    viewModel.inputText = String(repeating: "a", count: ContentLimits.maximumTextLength + 1)
    await viewModel.submit()
    #expect(viewModel.state == .failed(.inputTooLong(limit: ContentLimits.maximumTextLength)))
    #expect(await expansion.requests.isEmpty)
  }

  // MARK: Cancel and retry

  @Test func cancelStopsRequestAndKeepsFragmentForRetry() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.hang)
    await expansion.enqueue(.candidates([candidate("Hello there")]))
    viewModel.inputText = "Hello"

    let task = Task { await viewModel.submit() }
    await waitUntil { await expansion.requests.count == 1 }
    await viewModel.cancel()
    await task.value

    #expect(viewModel.state == .idle)
    #expect(viewModel.candidates.isEmpty)
    #expect(viewModel.submittedFragment == "Hello")
    #expect(viewModel.showsRetryAction)
    #expect(await expansion.cancelCount == 1)

    await viewModel.retry()
    #expect(viewModel.state == .ready)
    #expect(viewModel.candidates.map(\.text) == ["Hello there"])
  }

  @Test func cancelWithoutRequestIsNoOp() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await viewModel.cancel()
    #expect(await expansion.cancelCount == 0)
    #expect(viewModel.state == .idle)
  }

  @Test func failureShowsErrorAndRetryReusesFragment() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.failure(.timedOut))
    await expansion.enqueue(.candidates([candidate("Hello there")]))

    viewModel.inputText = "Hello"
    await viewModel.submit()
    #expect(viewModel.state == .failed(.timedOut))
    #expect(viewModel.failure == .timedOut)
    #expect(viewModel.canRetry)

    // Retry uses the submitted fragment, not the changed field.
    viewModel.inputText = "changed"
    await viewModel.retry()
    #expect(viewModel.state == .ready)
    let requests = await expansion.requests
    #expect(requests.map(\.fragment) == ["Hello", "Hello"])
  }

  @Test func retryWithoutFragmentIsNoOp() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await viewModel.retry()
    #expect(await expansion.requests.isEmpty)
    #expect(viewModel.state == .idle)
  }

  @Test func regenerateReplacesCandidatesAndKeepsFragment() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let first = candidate("First wording")
    let second = candidate("Second wording")
    await expansion.enqueue(.candidates([first]))
    await expansion.enqueue(.candidates([second]))

    viewModel.inputText = "hello"
    await viewModel.submit()
    #expect(viewModel.candidates == [first])
    await viewModel.regenerate()

    #expect(viewModel.candidates == [second])
    #expect(viewModel.submittedFragment == "hello")
    #expect(await expansion.requests.count == 2)
  }

  // MARK: Result states

  @Test func partialResultKeepsCandidatesAndFlagsThem() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.partial([candidate("Only valid one")]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    #expect(viewModel.state == .ready)
    #expect(viewModel.isPartial)
    #expect(viewModel.candidates.count == 1)
  }

  @Test func partialFlagIsClearedByTheNextCompleteResult() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.partial([candidate("Partial")]))
    await expansion.enqueue(.candidates([candidate("Complete")]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    #expect(viewModel.isPartial)
    await viewModel.regenerate()
    #expect(!viewModel.isPartial)
  }

  @Test func emptyResultShowsEmptyStateAndAllowsRetry() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.candidates([]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    #expect(viewModel.state == .empty)
    #expect(viewModel.canRetry)
    #expect(!viewModel.canRegenerate)
  }

  @Test func modelUnavailableOffersManualFallback() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.failure(.modelUnavailable))
    viewModel.inputText = "I need water"
    await viewModel.submit()
    #expect(viewModel.isModelUnavailable)
    #expect(viewModel.showsManualFallback)
  }

  @Test func manualSpeakCreatesUserAuthoredCandidateWithoutModel() async {
    let (viewModel, expansion, _, tts) = makeViewModel()
    await expansion.enqueue(.failure(.modelUnavailable))
    viewModel.inputText = "I need water"
    await viewModel.submit()

    await viewModel.speakTypedText()

    #expect(viewModel.state == .ready)
    #expect(viewModel.candidates.count == 1)
    #expect(viewModel.candidates.first?.isUserAuthored == true)
    #expect(await tts.lastUtterance?.text == "I need water")
    #expect(await expansion.requests.count == 1)
  }

  @Test func manualSpeakRecordsTheTextActuallySpoken() async {
    let (viewModel, expansion, saving, _) = makeViewModel()
    await expansion.enqueue(.failure(.modelUnavailable))
    viewModel.inputText = "hello"
    await viewModel.submit()
    // The user rewrites the field before choosing the manual path.
    viewModel.inputText = "I need water"

    await viewModel.speakTypedText()

    let selection = await saving.recordedSelections.first
    #expect(selection?.inputText == "I need water")
    #expect(selection?.candidate.text == "I need water")
  }

  @Test func manualSpeakClearsPartialNotice() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    await expansion.enqueue(.partial([]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    #expect(viewModel.state == .empty)
    #expect(viewModel.isPartial)

    await viewModel.speakTypedText()

    #expect(!viewModel.isPartial)
    #expect(viewModel.state == .ready)
  }

  // MARK: Speaking

  @Test func speakUsesCandidateTextAndRecordsHistory() async {
    let (viewModel, expansion, saving, tts) = makeViewModel(language: .brazilianPortuguese)
    let suggestion = candidate("Olá, tudo bem?")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "ola"
    await viewModel.submit()

    await viewModel.speak(suggestion.id)

    let utterance = await tts.lastUtterance
    #expect(utterance?.text == suggestion.text)
    #expect(utterance?.language == .brazilianPortuguese)
    #expect(viewModel.selectedCandidateID == suggestion.id)
    #expect(viewModel.speakingState == .idle)

    let selections = await saving.recordedSelections
    #expect(selections.count == 1)
    #expect(selections.first?.candidate == suggestion)
    #expect(selections.first?.inputText == "ola")
    #expect(selections.first?.language == .brazilianPortuguese)
  }

  @Test func resultModelMetadataReachesHistory() async {
    let metadata = LLMModelMetadata(
      id: "qwen3-1.7b-4bit", displayName: "Qwen3 1.7B", version: "4bit")
    let expansion = FakeExpansionService(modelMetadata: metadata)
    let saving = FakeCandidateSaving()
    let viewModel = ExpansionViewModel(
      expansionService: expansion, candidateSaving: saving, ttsService: FakeTTSService())
    let suggestion = candidate("Hello there")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    #expect(viewModel.candidates.first?.modelMetadata == metadata)
    #expect(viewModel.modelMetadata == metadata)

    await viewModel.speak(suggestion.id)
    let selection = await saving.recordedSelections.first
    #expect(selection?.spokenUtterance().modelMetadata == .localLLM(metadata))
  }

  @Test func speakingStateRunsWhilePlaybackIsActive() async {
    let (viewModel, expansion, _, tts) = makeViewModel(speechDuration: .seconds(60))
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    let task = Task { await viewModel.speak(suggestion.id) }
    await tts.waitUntilSpeaking()
    #expect(viewModel.isSpeaking)
    #expect(viewModel.canStopSpeaking)
    #expect(viewModel.canReplaySpeaking)

    await viewModel.stopSpeaking()
    await task.value
    #expect(viewModel.speakingState == .idle)
  }

  @Test func speakFailureKeepsCandidateListedAndRetryWorks() async {
    let (viewModel, expansion, _, tts) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    await tts.enqueueSpeakFailure(.voiceUnavailable)

    await viewModel.speak(suggestion.id)
    #expect(viewModel.speakingState == .failed(.voiceUnavailable))
    #expect(viewModel.candidates == [suggestion])

    await viewModel.retrySpeaking()
    #expect(viewModel.speakingState == .idle)
  }

  @Test func newerSpeakSupersedesOlderCompletion() async {
    let (viewModel, expansion, _, tts) = makeViewModel(speechDuration: .seconds(60))
    let first = candidate("First")
    let second = candidate("Second")
    await expansion.enqueue(.candidates([first, second]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    let firstSpeak = Task { await viewModel.speak(first.id) }
    await tts.waitUntilSpeaking()
    let secondSpeak = Task { await viewModel.speak(second.id) }
    await waitUntil { await tts.events.count == 2 }

    await viewModel.stopSpeaking()
    await firstSpeak.value
    await secondSpeak.value
    #expect(viewModel.speakingState == .idle)
    #expect(viewModel.speakingCandidateID == second.id)
  }

  @Test func historyFailureIsShownButDoesNotBlockSpeech() async {
    let historyRepository = FakeHistoryRepository()
    await historyRepository.injectError(.storageFailure, for: .historyAppend)
    let saving = FakeCandidateSaving(
      historyRecording: FakeHistoryRecording(repository: historyRepository))
    let expansion = FakeExpansionService()
    let tts = FakeTTSService()
    let viewModel = ExpansionViewModel(
      expansionService: expansion, candidateSaving: saving, ttsService: tts)
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    await viewModel.speak(suggestion.id)

    #expect(viewModel.historyError == .storageFailure)
    #expect(await tts.lastUtterance?.text == "Hello")
    viewModel.dismissHistoryError()
    #expect(viewModel.historyError == nil)
  }

  // MARK: Editing

  @Test func editMarksCandidateUserAuthoredAndSpeaksEditedText() async {
    let (viewModel, expansion, saving, tts) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    viewModel.beginEditing(suggestion.id)
    #expect(viewModel.editSession?.text == "Hello")
    viewModel.updateEditText("Hello, my friend")
    viewModel.commitEdit()

    #expect(viewModel.editSession == nil)
    let edited = viewModel.candidate(withID: suggestion.id)
    #expect(edited?.text == "Hello, my friend")
    #expect(edited?.isEdited == true)
    #expect(edited?.isUserAuthored == true)

    await viewModel.speak(suggestion.id)
    #expect(await tts.lastUtterance?.text == "Hello, my friend")
    let selections = await saving.recordedSelections
    #expect(selections.first?.candidate.isUserAuthored == true)
  }

  @Test func emptyEditIsRejectedAndKeepsSheetOpen() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    viewModel.beginEditing(suggestion.id)
    viewModel.updateEditText("   ")
    viewModel.commitEdit()

    #expect(viewModel.editError == .emptyText)
    #expect(viewModel.editSession != nil)
    #expect(viewModel.candidate(withID: suggestion.id)?.text == "Hello")
  }

  @Test func tooLongEditIsRejected() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    viewModel.beginEditing(suggestion.id)
    viewModel.updateEditText(
      String(repeating: "a", count: ContentLimits.maximumTextLength + 1))
    viewModel.commitEdit()

    #expect(viewModel.editError == .textTooLong(limit: ContentLimits.maximumTextLength))
    #expect(viewModel.editSession != nil)
  }

  @Test func unchangedEditClosesWithoutMarking() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    viewModel.beginEditing(suggestion.id)
    viewModel.commitEdit()

    #expect(viewModel.editSession == nil)
    #expect(viewModel.candidate(withID: suggestion.id)?.isEdited == false)
  }

  @Test func cancelledEditKeepsOriginalText() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    viewModel.beginEditing(suggestion.id)
    viewModel.updateEditText("Changed")
    viewModel.cancelEditing()

    #expect(viewModel.editSession == nil)
    #expect(viewModel.candidate(withID: suggestion.id)?.text == "Hello")
  }

  // MARK: Saving

  @Test func saveAsPhraseStoresSelectionAndShowsFeedback() async {
    let (viewModel, expansion, saving, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    await viewModel.saveAsPhrase(suggestion.id)

    #expect(viewModel.savedCandidateIDs.contains(suggestion.id))
    #expect(viewModel.isShowingSaveFeedback)
    #expect(viewModel.saveError == nil)
    let saved = await saving.savedSelections
    #expect(saved.count == 1)
    #expect(saved.first?.candidate == suggestion)
    #expect(saved.first?.inputText == "hello")

    viewModel.dismissSaveFeedback()
    #expect(!viewModel.isShowingSaveFeedback)
  }

  @Test func editingASavedCandidateClearsTheSavedMarker() async {
    let (viewModel, expansion, _, _) = makeViewModel()
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    await viewModel.saveAsPhrase(suggestion.id)
    #expect(viewModel.savedCandidateIDs.contains(suggestion.id))

    viewModel.beginEditing(suggestion.id)
    viewModel.updateEditText("Hello, friend")
    viewModel.commitEdit()

    #expect(!viewModel.savedCandidateIDs.contains(suggestion.id))
  }

  @Test func saveFailureIsShownContentFree() async {
    let phraseRepository = FakePhraseRepository()
    await phraseRepository.injectError(.storageFailure, for: .phraseAdd)
    let saving = FakeCandidateSaving(phraseRepository: phraseRepository)
    let expansion = FakeExpansionService()
    let viewModel = ExpansionViewModel(
      expansionService: expansion, candidateSaving: saving, ttsService: FakeTTSService())
    let suggestion = candidate("Hello")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()

    await viewModel.saveAsPhrase(suggestion.id)

    #expect(viewModel.saveError == .storageFailure)
    #expect(!viewModel.isShowingSaveFeedback)
    #expect(!viewModel.savedCandidateIDs.contains(suggestion.id))
  }
}
