import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// Usability fixes of step U0: speak as typed at once, stop on leaving, and
/// state that outlives the view.
@Suite("Communicate usability (U0)")
@MainActor
struct ExpansionUsabilityTests {
  private func makeViewModel(
    speechDuration: Duration = .zero
  ) -> (ExpansionViewModel, FakeExpansionService, FakeCandidateSaving, FakeTTSService) {
    let expansion = FakeExpansionService()
    let saving = FakeCandidateSaving()
    let tts = FakeTTSService(speechDuration: speechDuration)
    let viewModel = ExpansionViewModel(
      expansionService: expansion, candidateSaving: saving, ttsService: tts)
    return (viewModel, expansion, saving, tts)
  }

  private func waitUntil(_ condition: @escaping () async -> Bool) async {
    for _ in 0..<10_000 {
      if await condition() {
        return
      }
      await Task.yield()
    }
    Issue.record("condition not met")
  }

  @Test func typedTextCanBeSpokenWithoutAnyRequest() async {
    let (viewModel, expansion, _, tts) = makeViewModel()
    #expect(!viewModel.canSpeakTypedText)
    viewModel.inputText = "  \n"
    #expect(!viewModel.canSpeakTypedText)
    viewModel.inputText = "I need water"
    #expect(viewModel.canSpeakTypedText)

    await viewModel.speakTypedText()

    #expect(await tts.lastUtterance?.text == "I need water")
    #expect(await expansion.requests.isEmpty)
    #expect(viewModel.state == .idle)
    #expect(viewModel.stateChangeCount == 0)
    #expect(viewModel.candidates.map(\.text) == ["I need water"])
    #expect(!viewModel.canRegenerate)
  }

  @Test func speakingTypedTextLeavesARunningRequestAlone() async {
    let (viewModel, expansion, _, tts) = makeViewModel()
    await expansion.enqueue(.hang)
    viewModel.inputText = "Hello"
    let task = Task { await viewModel.submit() }
    await waitUntil { await expansion.requests.count == 1 }

    await viewModel.speakTypedText()

    #expect(await tts.lastUtterance?.text == "Hello")
    #expect(viewModel.state == .expanding)
    #expect(viewModel.candidates.isEmpty)
    await viewModel.cancel()
    await task.value
  }

  @Test func typedWordsSpokenFromTheirCardAreTheirOwnSource() async {
    let (viewModel, expansion, saving, _) = makeViewModel()
    await expansion.enqueue(.candidates([Candidate(text: "Hello there")]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    viewModel.inputText = "I need water"
    await viewModel.speakTypedText()

    let manual = viewModel.candidates.last
    await viewModel.speak(manual?.id ?? .init())

    let selections = await saving.recordedSelections
    #expect(selections.map(\.inputText) == ["I need water", "I need water"])
  }

  @Test func leavingStopsSpeechAndKeepsTextAndSuggestions() async {
    let (viewModel, expansion, _, tts) = makeViewModel(speechDuration: .seconds(60))
    let suggestion = Candidate(text: "Hello there")
    await expansion.enqueue(.candidates([suggestion]))
    viewModel.inputText = "hello"
    await viewModel.submit()
    let task = Task { await viewModel.speak(suggestion.id) }
    await tts.waitUntilSpeaking()

    await viewModel.leaveScreen()
    await task.value

    #expect(viewModel.speakingState == .idle)
    #expect(await tts.speakingState == .idle)
    #expect(viewModel.inputText == "hello")
    #expect(viewModel.candidates == [suggestion])
  }

  @Test func leavingKeepsAShownSpeechFailure() async {
    let (viewModel, _, _, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.voiceUnavailable)
    viewModel.inputText = "hello"
    await viewModel.speakTypedText()

    await viewModel.leaveScreen()

    #expect(viewModel.speakingState == .failed(.voiceUnavailable))
  }

  @Test func storeKeepsOneViewModelPerSpeechService() {
    let store = ExpansionSessionStore()
    let tts = FakeTTSService()
    let first = store.viewModel(
      expansionService: FakeExpansionService(), candidateSaving: FakeCandidateSaving(),
      ttsService: tts)
    first.inputText = "kept"
    let again = store.viewModel(
      expansionService: FakeExpansionService(), candidateSaving: FakeCandidateSaving(),
      ttsService: tts)
    let other = store.viewModel(
      expansionService: FakeExpansionService(), candidateSaving: FakeCandidateSaving(),
      ttsService: FakeTTSService())

    #expect(again === first)
    #expect(again.inputText == "kept")
    #expect(other !== first)
  }

  @Test func copyStringsAreTranslated() {
    #expect(CopySentenceStrings(localeIdentifier: "en").copiedLabel == "Copied")
    #expect(CopySentenceStrings(localeIdentifier: "pt-BR").copiedLabel == "Copiado")
  }
}
