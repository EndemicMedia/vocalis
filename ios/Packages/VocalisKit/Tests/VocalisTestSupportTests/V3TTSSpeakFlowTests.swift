import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("V3 phrase-speak state machine and cancel safety (V3-T11)")
struct V3TTSSpeakFlowTests {
  @Test func speakPhraseResolvesDefaultVoiceAndEndsPaused() async {
    let stack = V3FlowStack()
    let spokenAt = LocalDataFixtures.referenceDate

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: spokenAt
    )

    #expect(outcome == .completed)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.displayedLanguage == .english)
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.harness.isPaused)
    #expect(await stack.harness.canReplay)
    #expect(await stack.harness.stateChangeCount == 2)
    #expect(
      await stack.harness.lastVoiceAvailability
        == .available(voice: TTSFixtures.englishPremium))

    let expectedUtterance = TTSUtterance(
      text: TTSFixtures.englishPhrase,
      language: .english,
      voice: TTSFixtures.englishPremium
    )
    #expect(await stack.service.events == [.speak(expectedUtterance)])
    #expect(await stack.service.lastUtterance == expectedUtterance)
    #expect(await stack.service.speakingState == .idle)
    #expect(await stack.harness.lastHistoryResult?.entry?.text == TTSFixtures.englishPhrase)
  }

  @Test func stopCancelsDelayedSpeakKeepsTextAndReplayWorks() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakResponse(.delayed(.seconds(60)))

    let call = Task {
      await stack.harness.speakPhrase(
        text: TTSFixtures.englishPhrase,
        language: .english,
        spokenAt: LocalDataFixtures.referenceDate
      )
    }
    await stack.service.waitUntilSpeaking()

    #expect(await stack.harness.speakingState == .speaking)
    #expect(await stack.harness.isSpeaking)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)

    await stack.harness.stop()
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.harness.failure == nil)
    #expect(await stack.harness.isPaused)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await call.value == .cancelled)

    let expectedUtterance = TTSUtterance(
      text: TTSFixtures.englishPhrase,
      language: .english,
      voice: TTSFixtures.englishPremium
    )
    #expect(await stack.service.events == [.speak(expectedUtterance), .stop])

    let replayOutcome = await stack.harness.replay()
    #expect(replayOutcome == .completed)
    #expect(
      await stack.service.events == [
        .speak(expectedUtterance), .stop, .replay(expectedUtterance),
      ])
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.recording.calls.count == 1)
  }

  @Test func replayAddsNoHistoryEntryAndReplaysSameUtterance() async {
    let stack = V3FlowStack()
    let spokenAt = LocalDataFixtures.referenceDate
    let first = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: spokenAt
    )
    #expect(first == .completed)

    let replay = await stack.harness.replay()
    #expect(replay == .completed)

    let expectedUtterance = TTSUtterance(
      text: TTSFixtures.englishPhrase,
      language: .english,
      voice: TTSFixtures.englishPremium
    )
    #expect(
      await stack.service.events == [
        .speak(expectedUtterance), .replay(expectedUtterance),
      ])
    #expect(await stack.recording.calls.count == 1)
    #expect(await stack.history.storedEntries().count == 1)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
  }

  @Test func failureKeepsTextAndReplayRetriesWithSameUtterance() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakFailure(.synthesisFailed)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    #expect(outcome == .failed(.synthesisFailed))
    #expect(await stack.harness.speakingState == .failed(.synthesisFailed))
    #expect(await stack.harness.failure == .synthesisFailed)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.displayedLanguage == .english)
    #expect(!(await stack.harness.isPaused))
    #expect(await stack.harness.canReplay)
    #expect(await stack.harness.lastHistoryResult?.entry?.text == TTSFixtures.englishPhrase)
    #expect(
      await stack.service.events == [
        .speak(
          TTSUtterance(
            text: TTSFixtures.englishPhrase,
            language: .english,
            voice: TTSFixtures.englishPremium
          ))
      ])

    let retryOutcome = await stack.harness.retry()
    #expect(retryOutcome == .completed)
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.harness.failure == nil)
    #expect(await stack.service.speakingState == .idle)
    #expect(await stack.service.events.count == 2)
    #expect(await stack.recording.calls.count == 1)
    #expect(await stack.history.storedEntries().count == 1)
  }

  @Test func retryFailureKeepsReplayTargetForAnotherAttempt() async {
    let stack = V3FlowStack()
    await stack.service.enqueueReplayFailure(.audioUnavailable)

    let first = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )
    #expect(first == .completed)
    let retry = await stack.harness.retry()
    #expect(retry == .failed(.audioUnavailable))
    #expect(await stack.harness.speakingState == .failed(.audioUnavailable))
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.canReplay)

    let final = await stack.harness.retry()
    #expect(final == .completed)
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.recording.calls.count == 1)
  }

  @Test func stopClearsFailureAndKeepsReplayTarget() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakFailure(.audioUnavailable)

    let failed = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese
    )
    #expect(failed == .failed(.audioUnavailable))
    #expect(await stack.harness.failure == .audioUnavailable)

    await stack.harness.stop()
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.harness.failure == nil)
    #expect(await stack.harness.displayedText == TTSFixtures.portuguesePhrase)
    #expect(await stack.harness.canReplay)

    let replay = await stack.harness.replay()
    #expect(replay == .completed)
    #expect(await stack.service.events.count == 3)
  }

  @Test func missingPortugueseVoiceUsesCatalogFallbackAndKeepsLanguage() async {
    let stack = V3FlowStack(voices: TTSFixtures.englishOnlyVoices)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate
    )

    #expect(outcome == .completed)
    #expect(
      await stack.harness.lastVoiceAvailability
        == .unavailable(language: .brazilianPortuguese, fallback: TTSFixtures.englishPremium))
    #expect(await stack.harness.displayedLanguage == .brazilianPortuguese)
    #expect(
      await stack.service.events == [
        .speak(
          TTSUtterance(
            text: TTSFixtures.portuguesePhrase,
            language: .brazilianPortuguese,
            voice: TTSFixtures.englishPremium
          ))
      ])
    let entry = await stack.history.storedEntries().first
    #expect(entry?.language == .brazilianPortuguese)
    #expect(entry?.source == .phraseBank)
    #expect(entry?.text == TTSFixtures.portuguesePhrase)
  }

  @Test func missingEnglishVoiceUsesPortugueseFallbackAndKeepsLanguage() async {
    let stack = V3FlowStack(voices: TTSFixtures.portugueseOnlyVoices)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )

    #expect(outcome == .completed)
    #expect(
      await stack.harness.lastVoiceAvailability
        == .unavailable(language: .english, fallback: TTSFixtures.portuguesePremium))
    #expect(await stack.harness.displayedLanguage == .english)
    #expect(
      await stack.service.lastUtterance?.voice == TTSFixtures.portuguesePremium)
    #expect(await stack.service.lastUtterance?.language == .english)
  }

  @Test func emptyCatalogFailsWithVoiceUnavailableWithoutSpeakingOrRecording() async {
    let stack = V3FlowStack(voices: TTSFixtures.emptyVoices)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )

    #expect(outcome == .failed(.voiceUnavailable))
    #expect(await stack.harness.speakingState == .failed(.voiceUnavailable))
    #expect(
      await stack.harness.lastVoiceAvailability
        == .unavailable(
          language: .english, fallback: nil))
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.displayedLanguage == .english)
    #expect(!(await stack.harness.canReplay))
    #expect(await stack.service.events.isEmpty)
    #expect(await stack.recording.calls.isEmpty)
    #expect(await stack.history.storedEntries().isEmpty)
  }

  @Test func invalidUtteranceIsRejectedBeforeCatalogServiceAndHistory() async {
    let stack = V3FlowStack()
    let first = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )
    #expect(first == .completed)
    let eventsAfterFirst = await stack.service.events
    let callsAfterFirst = await stack.recording.calls.count
    let availabilityAfterFirst = await stack.harness.lastVoiceAvailability

    let empty = await stack.harness.speakPhrase(text: " \n ", language: .english)
    #expect(empty == .failed(.emptyText))
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.lastVoiceAvailability == availabilityAfterFirst)

    let badRate = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase, language: .english, rate: 2)
    #expect(badRate == .failed(.invalidRate))
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)

    let badPitch = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase, language: .english, pitch: 0.1)
    #expect(badPitch == .failed(.invalidPitch))
    #expect(await stack.harness.speakingState == .failed(.invalidPitch))
    #expect(await stack.service.events == eventsAfterFirst)
    #expect(await stack.recording.calls.count == callsAfterFirst)
    #expect(await stack.history.storedEntries().count == 1)
  }

  @Test func rapidRetapSupersedesEarlierSpeechWithoutStaleState() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakResponses([
      .delayed(.seconds(60)),
      .delayed(.seconds(60)),
    ])
    let firstCall = Task {
      await stack.harness.speakPhrase(
        text: TTSFixtures.englishPhrase,
        language: .english,
        spokenAt: LocalDataFixtures.referenceDate
      )
    }
    await stack.service.waitUntilSpeaking()

    let secondCall = Task {
      await stack.harness.speakPhrase(
        text: TTSFixtures.portuguesePhrase,
        language: .brazilianPortuguese,
        spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(1)
      )
    }
    #expect(await firstCall.value == .cancelled)
    #expect(await stack.harness.speakingState == .speaking)
    #expect(await stack.harness.displayedText == TTSFixtures.portuguesePhrase)
    #expect(await stack.service.events.count == 2)

    await stack.harness.stop()
    #expect(await secondCall.value == .cancelled)
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.harness.displayedText == TTSFixtures.portuguesePhrase)
    #expect(await stack.service.speakingState == .idle)
    #expect(await stack.service.events.count == 3)
    #expect(await stack.harness.canReplay)
  }

  @Test func callerCancellationEndsPlaybackNormallyAndKeepsText() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakResponse(.delayed(.seconds(60)))

    let call = Task {
      await stack.harness.speakPhrase(
        text: TTSFixtures.englishPhrase,
        language: .english
      )
    }
    await stack.service.waitUntilSpeaking()
    call.cancel()

    #expect(await call.value == .cancelled)
    #expect(await stack.harness.speakingState == .idle)
    #expect(await stack.service.speakingState == .idle)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.canReplay)
    #expect(await stack.recording.calls.count == 1)
  }

  @Test func preferredVoiceRateAndPitchPassIntoUtterance() async {
    let stack = V3FlowStack()

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishSlowLowPitchUtterance.text,
      language: .english,
      preferredVoiceIdentifier: TTSFixtures.englishEnhanced.identifier,
      rate: TTSFixtures.slowRate,
      pitch: TTSFixtures.lowPitch
    )

    #expect(outcome == .completed)
    #expect(
      await stack.service.lastUtterance
        == TTSUtterance(
          text: TTSFixtures.englishSlowLowPitchUtterance.text,
          language: .english,
          voice: TTSFixtures.englishEnhanced,
          rate: TTSFixtures.slowRate,
          pitch: TTSFixtures.lowPitch
        ))
    #expect(await stack.recording.calls.count == 1)
  }

  @Test func replayWithoutAcceptedUtteranceFailsAndDisablesReplay() async {
    let stack = V3FlowStack()

    let outcome = await stack.harness.replay()

    #expect(outcome == .failed(.nothingToReplay))
    #expect(await stack.harness.speakingState == .failed(.nothingToReplay))
    #expect(!(await stack.harness.canReplay))
    #expect(await stack.service.events.isEmpty)
  }
}
