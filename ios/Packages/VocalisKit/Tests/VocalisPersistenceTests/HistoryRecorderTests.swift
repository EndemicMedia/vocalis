import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("HistoryRecorder")
struct HistoryRecorderTests {
  @Test func phraseBankSpeaksRecordSourceTextAndSpokenAtInOrder() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let recorder = HistoryRecorder(repository: repository)
    let earlier = LocalDataFixtures.referenceDate
    let later = earlier.addingTimeInterval(60)

    // Appended out of order on purpose: the list orders by spokenAt.
    let laterResult = try await recorder.recordPhraseSpeak(
      selectedText: " Até logo! ",
      language: .brazilianPortuguese,
      spokenAt: later
    )
    let earlierResult = try await recorder.recordPhraseSpeak(
      selectedText: "Good morning",
      language: .english,
      spokenAt: earlier
    )

    let laterEntry = try #require(laterResult.entry)
    let earlierEntry = try #require(earlierResult.entry)
    #expect(laterEntry.source == .phraseBank)
    #expect(laterEntry.text == " Até logo! ")
    #expect(laterEntry.language == .brazilianPortuguese)
    #expect(laterEntry.createdAt == later)
    #expect(earlierEntry.source == .phraseBank)
    #expect(earlierEntry.createdAt == earlier)

    // Exactly one entry per speak, newest first.
    let stored = try await repository.allHistoryEntries()
    #expect(stored == [laterEntry, earlierEntry])
    #expect(try storedHistoryCount(in: container) == 2)
  }

  @Test func disabledHistoryStoresNoPhraseSpeakText() async throws {
    let directory = try makeStoreDirectory()
    defer { removeStoreDirectory(directory) }
    let url = storeURL(in: directory)
    let container = try PersistenceStoreFactory.makeContainer(storeURL: url)
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let recorder = HistoryRecorder(repository: repository)
    let refusedText = "Never stored phrase"

    _ = try await repository.setHistoryEnabled(false)
    let savesBefore = probe.saveCount
    let result = try await recorder.recordPhraseSpeak(
      selectedText: refusedText,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    #expect(result == .historyDisabled)
    #expect(result.entry == nil)
    #expect(probe.saveCount == savesBefore)
    #expect(try storedHistoryCount(in: container) == 0)
    #expect(!containsUTF8(refusedText, in: try storeDirectoryBytes(at: directory)))

    // Positive control: the byte scan does see a phrase that is recorded.
    _ = try await repository.setHistoryEnabled(true)
    let keptText = "Kept phrase"
    _ = try await recorder.recordPhraseSpeak(
      selectedText: keptText,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )
    let bytesAfter = try storeDirectoryBytes(at: directory)
    #expect(containsUTF8(keptText, in: bytesAfter))
    #expect(!containsUTF8(refusedText, in: bytesAfter))
  }

  @Test func invalidTextThrowsWithoutWriting() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let recorder = HistoryRecorder(repository: repository)

    await expectError(.emptyText) {
      try await recorder.recordPhraseSpeak(
        selectedText: " \n ",
        language: .english,
        spokenAt: LocalDataFixtures.referenceDate
      )
    }
    #expect(try storedHistoryCount(in: container) == 0)
  }
}
