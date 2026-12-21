import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Asserts `operation` throws `expected` and records an issue otherwise.
private func expectRecordingError<T>(
  _ expected: RepositoryError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as RepositoryError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

@Suite("HistoryRecording contract and fake")
struct HistoryRecordingContractTests {
  @Test func phraseBankUtteranceMapsDraftAndRecordsWithSpokenAt() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    let recording = FakeHistoryRecording(repository: repository)
    let spokenAt = LocalDataFixtures.referenceDate.addingTimeInterval(-30)
    let utterance = SpokenUtterance.phraseBank(
      selectedText: " Olá, tudo bem? ",
      language: .brazilianPortuguese,
      spokenAt: spokenAt
    )

    #expect(utterance.selectedText == " Olá, tudo bem? ")
    #expect(utterance.language == .brazilianPortuguese)
    #expect(utterance.inputSource == .phraseBank)
    #expect(utterance.spokenAt == spokenAt)
    #expect(utterance.modelMetadata == .notApplicable)
    #expect(
      utterance.historyDraft()
        == HistoryDraft(
          text: " Olá, tudo bem? ",
          language: .brazilianPortuguese,
          source: .phraseBank,
          spokenAt: spokenAt
        ))

    let result = try await recording.record(utterance)

    guard case .recorded(let entry) = result else {
      Issue.record("expected recorded entry, got \(result)")
      return
    }
    #expect(entry.id == LocalDataFixtures.historyID(1))
    #expect(entry.text == " Olá, tudo bem? ")
    #expect(entry.language == .brazilianPortuguese)
    #expect(entry.source == .phraseBank)
    #expect(entry.createdAt == spokenAt)
    #expect(result.entry == entry)
    #expect(try await repository.allHistoryEntries() == [entry])
    #expect(await recording.calls == [utterance])
    #expect(await recording.recordedUtterances == [utterance])
    #expect(await recording.lastResult == result)
    #expect(await recording.lastError == nil)
  }

  @Test func recordPhraseSpeakConvenienceBuildsNotApplicableUtterance() async throws {
    let recording = FakeHistoryRecording()
    let spokenAt = LocalDataFixtures.referenceDate.addingTimeInterval(12)

    let result = try await recording.recordPhraseSpeak(
      selectedText: "Tudo bem?",
      language: .brazilianPortuguese,
      spokenAt: spokenAt
    )

    let expectedUtterance = SpokenUtterance.phraseBank(
      selectedText: "Tudo bem?",
      language: .brazilianPortuguese,
      spokenAt: spokenAt
    )
    #expect(result.entry?.text == "Tudo bem?")
    #expect(result.entry?.source == .phraseBank)
    #expect(result.entry?.createdAt == spokenAt)
    #expect(await recording.calls == [expectedUtterance])
    #expect(await recording.calls.first?.inputSource == .phraseBank)
    #expect(await recording.calls.first?.modelMetadata == .notApplicable)
  }

  @Test func spokenAtOrdersRecordedUtterancesNewestFirst() async throws {
    let recording = FakeHistoryRecording()
    let later = try await recording.recordPhraseSpeak(
      selectedText: "Later",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(20)
    )
    let earlier = try await recording.recordPhraseSpeak(
      selectedText: "Earlier",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(10)
    )

    #expect(later.entry?.createdAt == LocalDataFixtures.referenceDate.addingTimeInterval(20))
    #expect(earlier.entry?.createdAt == LocalDataFixtures.referenceDate.addingTimeInterval(10))
    #expect(try await recording.repository.allHistoryEntries().map(\.text) == ["Later", "Earlier"])
    #expect(
      try await recording.repository.allHistoryEntries().map(\.source)
        == [.phraseBank, .phraseBank])
    #expect(await recording.recordedUtterances.map(\.selectedText) == ["Later", "Earlier"])
  }

  @Test func historyDisabledReturnsHistoryDisabledAndStoresNothing() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    let recording = FakeHistoryRecording(repository: repository)
    _ = try await settings.setHistoryEnabled(false)
    let utterance = SpokenUtterance.phraseBank(
      selectedText: "Must not be stored",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    let result = try await recording.record(utterance)

    #expect(result == .historyDisabled)
    #expect(result.entry == nil)
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(await repository.storedTexts().isEmpty)
    #expect(await recording.calls == [utterance])
    #expect(await recording.recordedUtterances.isEmpty)
    #expect(await recording.lastResult == .historyDisabled)
    #expect(await recording.lastError == nil)
  }

  @Test func invalidUtteranceThrowsTypedErrorWithoutWriting() async throws {
    let repository = FakeHistoryRepository()
    let recording = FakeHistoryRecording(repository: repository)
    let empty = SpokenUtterance.phraseBank(
      selectedText: " \n",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )
    let tooLong = SpokenUtterance.phraseBank(
      selectedText: String(repeating: "a", count: 1_001),
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    #expect(throws: RepositoryError.emptyText) {
      try empty.validate()
    }
    await expectRecordingError(.emptyText) {
      try await recording.record(empty)
    }
    #expect(await recording.lastError == .emptyText)
    await expectRecordingError(.textTooLong(limit: 1_000)) {
      try await recording.record(tooLong)
    }

    #expect(await recording.lastError == .textTooLong(limit: 1_000))
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(await repository.storedTexts().isEmpty)
    #expect(await recording.calls == [empty, tooLong])
    #expect(await recording.recordedUtterances.isEmpty)
    #expect(await recording.lastResult == nil)
  }

  @Test func repositoryFailurePropagatesUnchangedAndNextCallCanSucceed() async throws {
    let repository = FakeHistoryRepository()
    await repository.injectError(.storageFailure, for: .historyAppend)
    let recording = FakeHistoryRecording(repository: repository)
    let utterance = SpokenUtterance.phraseBank(
      selectedText: "Retry after failure",
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    await expectRecordingError(.storageFailure) {
      try await recording.record(utterance)
    }
    #expect(try await repository.allHistoryEntries().isEmpty)
    #expect(await recording.calls == [utterance])
    #expect(await recording.recordedUtterances.isEmpty)
    #expect(await recording.lastResult == nil)
    #expect(await recording.lastError == .storageFailure)

    let retry = try await recording.record(utterance)

    #expect(retry.entry?.text == utterance.selectedText)
    #expect(retry.entry?.source == .phraseBank)
    #expect(await recording.recordedUtterances == [utterance])
    #expect(await recording.lastError == nil)
  }

  @Test func phraseSaveSourceAliasUsesSavedFromUtteranceAndKeepsHistoryEntry() async throws {
    #expect(PhraseSaveSource.savedFromUtterance == PhraseSource.savedFromUtterance)
    #expect(PhraseSaveSource.savedFromUtterance.rawValue == "savedFromUtterance")
    #expect(PhraseSource.allCases.contains(PhraseSaveSource.savedFromUtterance))

    let recording = FakeHistoryRecording()
    let phraseRepository = FakePhraseRepository()
    let spoken = try await recording.recordPhraseSpeak(
      selectedText: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate
    )
    guard let entry = spoken.entry else {
      Issue.record("expected recorded history entry")
      return
    }

    let phrase = try await phraseRepository.savePhrase(from: entry)

    #expect(phrase.source == PhraseSaveSource.savedFromUtterance)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.text == entry.text)
    #expect(phrase.language == entry.language)
    #expect(!phrase.isFavorite)
    #expect(try await recording.repository.allHistoryEntries() == [entry])
  }

  @Test func historyDraftSpokenAtIsOptionalAndDefaultIsNil() async throws {
    let draft = HistoryDraft(text: "Implicit time", language: .english, source: .text)
    #expect(draft.spokenAt == nil)

    let repository = FakeHistoryRepository()
    let explicitDate = LocalDataFixtures.referenceDate.addingTimeInterval(-100)
    let explicit = try await repository.appendHistoryEntry(
      HistoryDraft(
        text: "Explicit time",
        language: .english,
        source: .phraseBank,
        spokenAt: explicitDate
      ))
    let implicit = try await repository.appendHistoryEntry(draft)
    let nextImplicit = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Next implicit", language: .english, source: .text))

    #expect(explicit.entry?.createdAt == explicitDate)
    #expect(implicit.entry?.createdAt == LocalDataFixtures.referenceDate)
    #expect(nextImplicit.entry?.createdAt == LocalDataFixtures.referenceDate.addingTimeInterval(1))
    #expect(
      try await repository.allHistoryEntries().map(\.text)
        == ["Next implicit", "Implicit time", "Explicit time"])
  }
}
