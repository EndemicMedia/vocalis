import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("V3 phrase-speak history, CRUD and save-as-phrase (V3-T11)")
struct V3PhraseSpeakHistoryTests {
  @Test func acceptedSpeaksRecordOnePhraseBankEntryPerAttemptInOrder() async throws {
    let stack = V3FlowStack()
    let englishAt = LocalDataFixtures.referenceDate
    let portugueseAt = englishAt.addingTimeInterval(60)

    let english = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: englishAt
    )
    let portuguese = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: portugueseAt
    )

    #expect(english == .completed)
    #expect(portuguese == .completed)
    let entries = try await stack.history.allHistoryEntries()
    #expect(entries.count == 2)
    #expect(entries.map(\.text) == [TTSFixtures.portuguesePhrase, TTSFixtures.englishPhrase])
    #expect(entries.map(\.language) == [.brazilianPortuguese, .english])
    #expect(entries.map(\.source) == [.phraseBank, .phraseBank])
    #expect(entries.map(\.createdAt) == [portugueseAt, englishAt])

    let recorded = await stack.recording.recordedUtterances
    #expect(recorded.count == 2)
    #expect(
      recorded.map(\.selectedText) == [
        TTSFixtures.englishPhrase, TTSFixtures.portuguesePhrase,
      ])
    #expect(recorded.allSatisfy { $0.inputSource == .phraseBank })
    #expect(recorded.allSatisfy { $0.modelMetadata == .notApplicable })
    #expect(recorded.map(\.spokenAt) == [englishAt, portugueseAt])
    #expect(await stack.history.callCount(for: .historyAppend) == 2)
  }

  @Test func stopAndReplayNeverAddDuplicateHistoryEntries() async throws {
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
    await stack.harness.stop()
    #expect(await call.value == .cancelled)
    #expect(await stack.harness.replay() == .completed)

    let entries = try await stack.history.allHistoryEntries()
    #expect(entries.count == 1)
    #expect(entries.first?.text == TTSFixtures.englishPhrase)
    #expect(entries.first?.source == .phraseBank)
    #expect(await stack.recording.calls.count == 1)
    #expect(await stack.history.callCount(for: .historyAppend) == 1)
  }

  @Test func historyDisabledSpeaksWhileStoringNothingAndReenablesCleanly() async throws {
    let disabled = AppSettings(
      isHistoryEnabled: false,
      profile: ProfileBasics(displayName: nil, primaryLanguage: .english)
    )
    let stack = V3FlowStack(settingsSeed: disabled)

    let refusedOutcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )

    #expect(refusedOutcome == .completed)
    #expect(await stack.harness.lastHistoryResult == .historyDisabled)
    #expect(await stack.harness.lastHistoryError == nil)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.service.events.count == 1)
    #expect(try await stack.history.allHistoryEntries().isEmpty)
    #expect(await stack.history.storedTexts().isEmpty)
    #expect(await stack.history.disabledAppendCount == 1)
    #expect(await stack.recording.calls.count == 1)
    #expect(await stack.recording.recordedUtterances.isEmpty)

    _ = try await stack.settings.setHistoryEnabled(true)
    let recordedOutcome = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese
    )
    #expect(recordedOutcome == .completed)
    #expect(await stack.harness.lastHistoryResult?.entry?.text == TTSFixtures.portuguesePhrase)
    let texts = try await stack.history.allHistoryEntries().map(\.text)
    #expect(texts == [TTSFixtures.portuguesePhrase])
    #expect(!texts.contains(TTSFixtures.englishPhrase))
    #expect(await stack.history.disabledAppendCount == 1)
    #expect(await stack.recording.recordedUtterances.count == 1)
  }

  @Test func historyFailureDoesNotBlockSpeechAndNextSpeakRecords() async throws {
    let stack = V3FlowStack()
    await stack.history.injectError(.storageFailure, for: .historyAppend)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )

    #expect(outcome == .completed)
    #expect(await stack.harness.lastHistoryError == .storageFailure)
    #expect(await stack.harness.lastHistoryResult == nil)
    #expect(await stack.service.events.count == 1)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(try await stack.history.allHistoryEntries().isEmpty)
    #expect(await stack.harness.replay() == .completed)

    let next = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese
    )
    #expect(next == .completed)
    #expect(await stack.harness.lastHistoryError == nil)
    let entries = try await stack.history.allHistoryEntries()
    #expect(entries.map(\.text) == [TTSFixtures.portuguesePhrase])
  }

  @Test func historyCRUDSearchSaveAsPhraseAndUndoWorkTogether() async throws {
    let stack = V3FlowStack()
    let phrases = FakePhraseRepository()
    let base = LocalDataFixtures.referenceDate
    let water = LocalDataFixtures.starterPhrases[3].text
    _ = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: base
    )
    _ = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: base.addingTimeInterval(1)
    )
    _ = await stack.harness.speakPhrase(
      text: water,
      language: .brazilianPortuguese,
      spokenAt: base.addingTimeInterval(2)
    )

    let all = try await stack.history.allHistoryEntries()
    #expect(all.count == 3)
    #expect(try await stack.history.searchHistory("agua").map(\.text) == [water])
    #expect(
      try await stack.history.searchHistory("TUDO").map(\.text) == [TTSFixtures.portuguesePhrase])

    let savedEntry = try #require(all.first { $0.text == TTSFixtures.englishPhrase })
    let savedPhrase = try await phrases.savePhrase(from: savedEntry)
    #expect(savedPhrase.text == savedEntry.text)
    #expect(savedPhrase.language == savedEntry.language)
    #expect(savedPhrase.source == .savedFromUtterance)
    #expect(!savedPhrase.isFavorite)
    #expect(try await phrases.allPhrases() == [savedPhrase])
    #expect(try await stack.history.allHistoryEntries().contains(savedEntry))

    let deletion = try await phrases.deletePhrase(id: savedPhrase.id)
    #expect(try await phrases.allPhrases().isEmpty)
    #expect(await phrases.pendingUndoCount == 1)
    let restored = try await phrases.undoPhraseDeletion(deletion)
    #expect(restored == savedPhrase)
    #expect(try await phrases.allPhrases() == [savedPhrase])
    await expectUndoUnavailable {
      try await phrases.undoPhraseDeletion(deletion)
    }

    try await stack.history.deleteHistoryEntry(id: savedEntry.id)
    #expect(try await stack.history.allHistoryEntries().count == 2)
    #expect(
      try await stack.history.allHistoryEntries().map(\.text) == [
        water, TTSFixtures.portuguesePhrase,
      ])
    #expect(try await stack.history.searchHistory("hello").isEmpty)

    try await stack.history.clearHistory()
    #expect(try await stack.history.allHistoryEntries().isEmpty)
    try await stack.history.clearHistory()
    #expect(try await stack.history.allHistoryEntries().isEmpty)
  }
}

private func expectUndoUnavailable(
  _ operation: () async throws -> PhraseItem
) async {
  do {
    _ = try await operation()
    Issue.record("expected undoUnavailable, but the call succeeded")
  } catch let error as RepositoryError {
    #expect(error == .undoUnavailable)
  } catch {
    Issue.record("expected undoUnavailable, got \(error)")
  }
}
