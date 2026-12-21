import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func expectRepositoryError<T>(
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

@Suite("Fake scripted errors and atomicity (V2-T10)")
struct FakeRepositoryScriptingTests {
  @Test func injectedPhraseAddErrorWritesNothingAndIsOneShot() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    await repository.injectError(.storageFailure, for: .phraseAdd)

    await expectRepositoryError(.storageFailure) {
      try await repository.addPhrase(LocalDataFixtures.englishContent)
    }
    #expect(try await repository.allPhrases() == LocalDataFixtures.starterPhrases)
    #expect(await repository.writeCount == 0)
    #expect(await repository.callCount(for: .phraseAdd) == 1)

    // One-shot: the same call now succeeds with the first fake ID.
    let added = try await repository.addPhrase(LocalDataFixtures.englishContent)
    #expect(added.id == LocalDataFixtures.phraseID(1))
    #expect(await repository.callCount(for: .phraseAdd) == 2)
  }

  @Test func injectedErrorsFireInFIFOOrder() async throws {
    let repository = FakePhraseRepository()
    await repository.injectError(.storageFailure, for: .phraseAdd)
    await repository.injectError(.storeCorrupted, for: .phraseAdd)

    await expectRepositoryError(.storageFailure) {
      try await repository.addPhrase(LocalDataFixtures.englishContent)
    }
    await expectRepositoryError(.storeCorrupted) {
      try await repository.addPhrase(LocalDataFixtures.englishContent)
    }
    _ = try await repository.addPhrase(LocalDataFixtures.englishContent)
    #expect(try await repository.allPhrases().count == 1)
  }

  @Test func injectedErrorPrecedesValidationAndLeavesStoreUntouched() async throws {
    // Pinned semantics: scripted behavior fires before validation, so the
    // scripted error is observed even for input that would also fail.
    let repository = FakePhraseRepository()
    await repository.injectError(.storageFailure, for: .phraseUpdate)
    let missing = LocalDataFixtures.fixtureID(99)

    await expectRepositoryError(.storageFailure) {
      try await repository.updatePhrase(
        id: missing, with: PhraseContent(text: "", language: .english))
    }
    await expectRepositoryError(.notFound(id: missing)) {
      try await repository.updatePhrase(
        id: missing, with: PhraseContent(text: "Hi", language: .english))
    }
  }

  @Test func injectedErrorsCoverEveryMutationWithoutPartialWrites() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let target = LocalDataFixtures.starterPhrases[0]
    let before = try await repository.allPhrases()

    await repository.injectError(.storageFailure, for: .phraseUpdate)
    await expectRepositoryError(.storageFailure) {
      try await repository.updatePhrase(
        id: target.id, with: PhraseContent(text: "Changed", language: .english))
    }

    await repository.injectError(.storageFailure, for: .phraseSetFavorite)
    await expectRepositoryError(.storageFailure) {
      try await repository.favoritePhrase(id: target.id)
    }

    await repository.injectError(.storageFailure, for: .phraseDelete)
    await expectRepositoryError(.storageFailure) {
      try await repository.deletePhrase(id: target.id)
    }
    #expect(await repository.pendingUndoCount == 0)

    #expect(try await repository.allPhrases() == before)
    #expect(await repository.writeCount == 0)
  }

  @Test func injectedUndoErrorKeepsTokenValidForRetry() async throws {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let target = LocalDataFixtures.starterPhrases[1]
    let deletion = try await repository.deletePhrase(id: target.id)

    await repository.injectError(.storageFailure, for: .phraseUndo)
    await expectRepositoryError(.storageFailure) {
      try await repository.undoPhraseDeletion(deletion)
    }
    // The failed undo consumed nothing: the token still works, once.
    #expect(await repository.pendingUndoCount == 1)
    let restored = try await repository.undoPhraseDeletion(deletion)
    #expect(restored == target)
    #expect(await repository.pendingUndoCount == 0)
  }

  @Test func injectedHistoryErrorsWriteNothing() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Kept", language: .english, source: .text))

    await repository.injectError(.storageFailure, for: .historyAppend)
    await expectRepositoryError(.storageFailure) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: "Lost", language: .english, source: .text))
    }
    #expect(await repository.storedTexts() == ["Kept"])
    #expect(await repository.disabledAppendCount == 0)

    let keptID = try await repository.allHistoryEntries()[0].id
    await repository.injectError(.storageFailure, for: .historyDelete)
    await expectRepositoryError(.storageFailure) {
      try await repository.deleteHistoryEntry(id: keptID)
    }
    await repository.injectError(.storageFailure, for: .historyClear)
    await expectRepositoryError(.storageFailure) {
      try await repository.clearHistory()
    }
    #expect(await repository.storedTexts() == ["Kept"])

    await repository.clearScriptedCalls()
    #expect(await repository.callCount(for: .historyAppend) == 2)
    _ = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Again", language: .english, source: .text))
    #expect(await repository.storedTexts() == ["Again", "Kept"])
  }

  @Test func injectedHistoryAppendErrorPrecedesDisabledModeAccounting() async throws {
    let settings = FakeSettingsRepository(settings: LocalDataFixtures.historyDisabledSettings)
    let repository = FakeHistoryRepository(settings: settings)
    await repository.injectError(.storageFailure, for: .historyAppend)

    await expectRepositoryError(.storageFailure) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: "Never stored", language: .english, source: .text))
    }
    #expect(await repository.disabledAppendCount == 0)
    #expect(await repository.storedTexts().isEmpty)

    // Queue drained: now the disabled-mode path runs normally.
    let result = try await repository.appendHistoryEntry(
      HistoryDraft(text: "Never stored", language: .english, source: .text))
    #expect(result == .historyDisabled)
    #expect(await repository.disabledAppendCount == 1)
  }

  @Test func injectedSettingsErrorsLeaveSettingsUnchanged() async throws {
    let repository = FakeSettingsRepository()
    await repository.injectError(.storageFailure, for: .settingsSetHistoryEnabled)
    await expectRepositoryError(.storageFailure) {
      try await repository.setHistoryEnabled(false)
    }
    await repository.injectError(.storageFailure, for: .settingsSetProfile)
    await expectRepositoryError(.storageFailure) {
      try await repository.setProfileBasics(LocalDataFixtures.namedProfile)
    }
    #expect(try await repository.settings() == LocalDataFixtures.defaultSettings)
    #expect(await repository.writeCount == 0)

    await repository.injectError(.storageFailure, for: .settingsRead)
    await expectRepositoryError(.storageFailure) {
      try await repository.settings()
    }
    #expect(try await repository.settings() == LocalDataFixtures.defaultSettings)
  }

  @Test func scriptedSettingsReadErrorFailsHistoryAppendAtomically() async throws {
    // The history fake reads the injected settings fake on every append,
    // so a scripted read failure surfaces from the append unchanged.
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    await settings.injectError(.storageFailure, for: .settingsRead)

    await expectRepositoryError(.storageFailure) {
      try await repository.appendHistoryEntry(
        HistoryDraft(text: "Not stored", language: .english, source: .text))
    }
    #expect(await repository.storedTexts().isEmpty)
  }

  @Test func scriptedDelaysSuspendButDoNotChangeOutcomes() async throws {
    let phrases = FakePhraseRepository()
    await phrases.setDelay(.zero, for: .phraseAdd)
    let first = try await phrases.addPhrase(LocalDataFixtures.englishContent)
    #expect(first.id == LocalDataFixtures.phraseID(1))

    // A one-millisecond scripted delay: asserted on outcome and call
    // count only, never on elapsed wall-clock time.
    await phrases.setDelay(.milliseconds(1), for: .phraseAdd)
    let second = try await phrases.addPhrase(LocalDataFixtures.portugueseContent)
    #expect(second.id == LocalDataFixtures.phraseID(2))
    #expect(await phrases.callCount(for: .phraseAdd) == 2)

    await phrases.clearScriptedCalls()
    let third = try await phrases.addPhrase(
      PhraseContent(text: "Third", language: .english))
    #expect(third.id == LocalDataFixtures.phraseID(3))
    #expect(await phrases.callCount(for: .phraseAdd) == 3)
  }

  @Test func delaysApplyPerOperationNotGlobally() async throws {
    let repository = FakePhraseRepository()
    await repository.setDelay(.milliseconds(1), for: .phraseDelete)
    let added = try await repository.addPhrase(LocalDataFixtures.englishContent)
    let deletion = try await repository.deletePhrase(id: added.id)
    #expect(deletion.phrase == added)
    #expect(await repository.callCount(for: .phraseAdd) == 1)
    #expect(await repository.callCount(for: .phraseDelete) == 1)
  }

  @Test func concurrentAppendsAllRecordWithUniqueIDs() async throws {
    let settings = FakeSettingsRepository()
    let repository = FakeHistoryRepository(settings: settings)
    let texts = (1...20).map { "Utterance \($0)" }

    await withTaskGroup(of: HistoryAppendResult.self) { group in
      for text in texts {
        group.addTask {
          do {
            return try await repository.appendHistoryEntry(
              HistoryDraft(text: text, language: .english, source: .text))
          } catch {
            return .historyDisabled
          }
        }
      }
      var results: [HistoryAppendResult] = []
      for await result in group {
        results.append(result)
      }
      #expect(results.allSatisfy { $0.entry != nil })
    }

    let entries = try await repository.allHistoryEntries()
    #expect(Set(entries.map(\.text)) == Set(texts))
    #expect(Set(entries.map(\.id)).count == texts.count)
    #expect(Set(entries.map(\.id)) == Set((1...20).map { LocalDataFixtures.historyID(UInt64($0)) }))
  }

  @Test func clearScriptedCallsDropsQueuedErrorsButKeepsCounts() async throws {
    let repository = FakeSettingsRepository()
    await repository.injectError(.storageFailure, for: .settingsSetHistoryEnabled)
    await repository.setDelay(.zero, for: .settingsSetHistoryEnabled)
    await repository.clearScriptedCalls()

    let settings = try await repository.setHistoryEnabled(false)
    #expect(!settings.isHistoryEnabled)
    #expect(await repository.callCount(for: .settingsSetHistoryEnabled) == 1)
  }
}
