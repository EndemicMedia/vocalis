import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// Pipeline tests from a phrase-bank tap to the output card and the speech
/// service (V3-T05). Phrases come from ``FakePhraseRepository`` and speech from
/// ``FakeTTSService``, so the pipeline is exercised against the frozen
/// protocols only (NFR-043, NFR-044).
@Suite("PhraseSpeakViewModel")
@MainActor
struct PhraseSpeakViewModelTests {
  /// Loads the first starter phrase in `language` through the real phrases
  /// view model and the fake repository, as a row tap would see it.
  private func storedPhrase(_ language: LanguageTag) async throws -> PhraseItem {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let phrases = PhrasesViewModel(repository: repository)
    await phrases.load()
    return try #require(phrases.phrases.first { $0.language == language })
  }

  private func makeViewModel(
    voices: [TTSVoice] = TTSFixtures.allVoices,
    speechDuration: Duration = .zero
  ) -> (PhraseSpeakViewModel, FakeTTSService) {
    let tts = FakeTTSService(speechDuration: speechDuration)
    let catalog = FakeTTSVoiceCatalog(voices: voices)
    return (PhraseSpeakViewModel(ttsService: tts, voiceCatalog: catalog), tts)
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

  // MARK: Tap -> speak

  @Test func phraseTapSpeaksImmediatelyWithMatchingVoice() async throws {
    let phrase = try await storedPhrase(.brazilianPortuguese)
    let (viewModel, tts) = makeViewModel()

    await viewModel.speak(phrase)

    let expected = TTSUtterance(
      text: phrase.text,
      language: .brazilianPortuguese,
      voice: TTSFixtures.portuguesePremium
    )
    #expect(viewModel.voiceNotice == nil)
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.outputCard.speakingState == .idle)
    #expect(viewModel.outputCard.isPaused)
    #expect(await tts.events == [.speak(expected)])
    #expect(await tts.lastUtterance == expected)
  }

  @Test func tapShowsSpeakingStateUntilPlaybackEnds() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))

    let speak = Task { await viewModel.speak(phrase) }
    await tts.waitUntilSpeaking()

    #expect(viewModel.isSpeaking)
    #expect(viewModel.canStop)
    #expect(viewModel.failure == nil)
    #expect(viewModel.displayedText == phrase.text)

    await viewModel.stop()
    await speak.value
    #expect(viewModel.outputCard.speakingState == .idle)
    #expect(viewModel.outputCard.canReplay)
  }

  // MARK: Cancel safety

  @Test func stopCancelsPlaybackAndKeepsTextForReplay() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))

    let speak = Task { await viewModel.speak(phrase) }
    await tts.waitUntilSpeaking()
    await viewModel.stop()
    await speak.value

    let expected = TTSUtterance(
      text: phrase.text, language: .english, voice: TTSFixtures.englishPremium)
    #expect(await tts.events == [.speak(expected), .stop])
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.outputCard.speakingState == .idle)
  }

  @Test func tappingAnotherPhraseSupersedesTheFirstTap() async throws {
    let first = try await storedPhrase(.english)
    let second = try await storedPhrase(.brazilianPortuguese)
    let (viewModel, tts) = makeViewModel(speechDuration: .seconds(60))

    let firstSpeak = Task { await viewModel.speak(first) }
    await tts.waitUntilSpeaking()
    let secondSpeak = Task { await viewModel.speak(second) }
    await waitUntil { await tts.events.count == 2 }

    #expect(viewModel.displayedText == second.text)
    #expect(await tts.lastUtterance?.text == second.text)
    #expect(await tts.lastUtterance?.language == .brazilianPortuguese)

    await viewModel.stop()
    await firstSpeak.value
    await secondSpeak.value
    #expect(viewModel.outputCard.speakingState == .idle)
  }

  @Test func stopAfterFailureClearsItAndKeepsText() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.synthesisFailed)

    await viewModel.speak(phrase)
    #expect(viewModel.failure == .synthesisFailed)

    await viewModel.stop()
    #expect(viewModel.failure == nil)
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.outputCard.speakingState == .idle)
  }

  // MARK: Error fallback and retry

  @Test func synthesisFailureKeepsTextAndRetrySpeaksAgain() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.synthesisFailed)

    await viewModel.speak(phrase)

    #expect(viewModel.failure == .synthesisFailed)
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.canRetry)
    #expect(viewModel.outputCard.canReplay)

    await viewModel.retry()
    #expect(viewModel.failure == nil)
    #expect(viewModel.outputCard.speakingState == .idle)
    #expect(viewModel.displayedText == phrase.text)
    #expect(await tts.events.count == 2)
  }

  @Test func retryFailureKeepsTextAndCanRetryAgain() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel()
    await tts.enqueueSpeakFailure(.synthesisFailed)
    await tts.enqueueSpeakFailure(.audioUnavailable)

    await viewModel.speak(phrase)
    await viewModel.retry()

    #expect(viewModel.failure == .audioUnavailable)
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.canRetry)
  }

  @Test func blankPhraseTextFailsWithoutCallingTheService() async {
    let phrase = PhraseItem(
      id: LocalDataFixtures.fixtureID(9),
      text: "   ",
      language: .english,
      createdAt: LocalDataFixtures.referenceDate,
      updatedAt: LocalDataFixtures.referenceDate
    )
    let (viewModel, tts) = makeViewModel()

    await viewModel.speak(phrase)

    #expect(viewModel.failure == .emptyText)
    #expect(viewModel.displayedText == nil)
    #expect(await tts.events.isEmpty)
  }

  // MARK: Voice fallback

  @Test func missingPortugueseVoiceFallsBackToEnglishAndExplains() async throws {
    let phrase = try await storedPhrase(.brazilianPortuguese)
    let (viewModel, tts) = makeViewModel(voices: TTSFixtures.englishOnlyVoices)

    await viewModel.speak(phrase)

    #expect(
      viewModel.voiceNotice
        == .usingFallback(
          language: .brazilianPortuguese, voiceName: TTSFixtures.englishPremium.name))
    #expect(await tts.lastUtterance?.voice == TTSFixtures.englishPremium)
    #expect(viewModel.displayedText == phrase.text)
  }

  @Test func noInstalledVoiceKeepsTextAndReportsNotice() async throws {
    let phrase = try await storedPhrase(.english)
    let (viewModel, tts) = makeViewModel(voices: [])
    await tts.enqueueSpeakFailure(.voiceUnavailable)

    await viewModel.speak(phrase)

    #expect(viewModel.voiceNotice == .noVoiceAvailable(language: .english))
    #expect(viewModel.failure == .voiceUnavailable)
    #expect(viewModel.displayedText == phrase.text)
    #expect(viewModel.canRetry)
  }

  @Test func nextSpeakClearsTheFallbackNotice() async throws {
    let portuguese = try await storedPhrase(.brazilianPortuguese)
    let english = try await storedPhrase(.english)
    let (viewModel, _) = makeViewModel(voices: TTSFixtures.englishOnlyVoices)

    await viewModel.speak(portuguese)
    #expect(viewModel.voiceNotice != nil)

    await viewModel.speak(english)
    #expect(viewModel.voiceNotice == nil)
  }

  @Test func preferredVoiceIdentifierIsUsed() async throws {
    let phrase = try await storedPhrase(.english)
    let tts = FakeTTSService()
    let viewModel = PhraseSpeakViewModel(
      ttsService: tts,
      voiceCatalog: FakeTTSVoiceCatalog(voices: TTSFixtures.allVoices),
      preferredVoiceIdentifier: TTSFixtures.englishStandard.identifier
    )

    await viewModel.speak(phrase)

    #expect(await tts.lastUtterance?.voice == TTSFixtures.englishStandard)
  }
}
