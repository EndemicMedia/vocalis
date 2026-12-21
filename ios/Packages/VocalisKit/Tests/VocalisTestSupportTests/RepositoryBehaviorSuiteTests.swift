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

/// Repository behavior exercised only through the frozen protocols, with
/// the deterministic fakes behind existentials. This is the suite view
/// models and the production repositories are held to; the production
/// conformance run belongs to A3's `VocalisPersistenceTests` (see handoff).
@Suite("Repository behavior via protocols (V2-T10)")
struct RepositoryBehaviorSuiteTests {
  @Test func phraseCRUDSearchFavoritesAndUndoThroughProtocol() async throws {
    let fakes = LocalDataFakes.make()
    let phrases: any PhraseRepository = fakes.phrases
    _ = try await LocalDataSeeder.seedStarterPhrases(into: phrases)

    #expect(try await phrases.allPhrases().count == 24)
    #expect(
      try await phrases.searchPhrases("agua").map(\.text) == ["Eu gostaria de um copo de água."])
    #expect(
      try await phrases.searchPhrases("AJUDA").map(\.text) == [
        "Muito obrigado pela ajuda.", "Pode me ajudar?",
      ])
    #expect(
      try await phrases.searchPhrases("saudacao").map(\.text) == ["Olá, tudo bem?", "Bom dia!"])
    #expect(try await phrases.favoritePhrases().count == 4)

    let english = try await phrases.phrases(matching: PhraseFilter(language: .english))
    #expect(english.count == 12)
    let favoritePortuguese = try await phrases.phrases(
      matching: PhraseFilter(favoritesOnly: true, language: .brazilianPortuguese))
    #expect(
      favoritePortuguese.map(\.text) == ["Bom dia!", "Estou me sentindo bem hoje."])

    let target = english[1]
    let favorited = try await phrases.favoritePhrase(id: target.id)
    #expect(favorited.isFavorite)
    #expect(favorited.createdAt == target.createdAt)

    let edited = try await phrases.updatePhrase(
      id: target.id,
      with: PhraseContent(text: "Yes, thanks!", language: .english, tags: ["reply", "polite"]))
    #expect(edited.text == "Yes, thanks!")
    #expect(edited.isFavorite)
    #expect(edited.source == .seeded)

    let deletion = try await phrases.deletePhrase(id: edited.id)
    #expect(try await phrases.searchPhrases("thanks").isEmpty)
    #expect(await fakes.phrases.pendingUndoCount == 1)
    let restored = try await phrases.undoPhraseDeletion(deletion)
    #expect(restored == edited)
    #expect(try await phrases.allPhrases().count == 24)
  }

  @Test func phraseValidationThroughProtocolWritesNothing() async throws {
    let fakes = LocalDataFakes.make()
    let phrases: any PhraseRepository = fakes.phrases

    await expectRepositoryError(.emptyText) {
      try await phrases.addPhrase(PhraseContent(text: " \n", language: .english))
    }
    await expectRepositoryError(.emptyTag) {
      try await phrases.addPhrase(
        PhraseContent(text: "Hi", language: .english, tags: ["ok", " "]))
    }
    await expectRepositoryError(.textTooLong(limit: 1_000)) {
      try await phrases.addPhrase(
        PhraseContent(text: LocalDataFixtures.textOverLimit, language: .english))
    }
    let atLimit = try await phrases.addPhrase(
      PhraseContent(text: LocalDataFixtures.textAtLimit, language: .english))
    #expect(atLimit.text.count == 1_000)
    #expect(try await phrases.allPhrases().count == 1)
  }

  @Test func validationRunsBeforeLookupOnUpdate() async throws {
    // V2-T04 review gap: validation-before-lookup. Invalid content wins over
    // a missing ID; only valid content reports notFound.
    let fakes = LocalDataFakes.make(phrases: LocalDataFixtures.starterPhrases)
    let phrases: any PhraseRepository = fakes.phrases
    let missing = LocalDataFixtures.fixtureID(99)

    await expectRepositoryError(.emptyText) {
      try await phrases.updatePhrase(
        id: missing, with: PhraseContent(text: " \n", language: .english))
    }
    await expectRepositoryError(.emptyTag) {
      try await phrases.updatePhrase(
        id: missing, with: PhraseContent(text: "Hi", language: .english, tags: [" "]))
    }
    await expectRepositoryError(.notFound(id: missing)) {
      try await phrases.updatePhrase(
        id: missing, with: PhraseContent(text: "Hi", language: .english))
    }

    // A rejected edit of an existing phrase changes nothing.
    let original = LocalDataFixtures.starterPhrases[0]
    await expectRepositoryError(.textTooLong(limit: 1_000)) {
      try await phrases.updatePhrase(
        id: original.id,
        with: PhraseContent(text: LocalDataFixtures.textOverLimit, language: .english))
    }
    #expect(try await phrases.allPhrases() == LocalDataFixtures.starterPhrases)
    #expect(await fakes.phrases.writeCount == 0)
  }

  @Test func rejectedAddDoesNotConsumeDeterministicIDs() async throws {
    let phrases: any PhraseRepository = LocalDataFakes.make().phrases
    await expectRepositoryError(.emptyText) {
      try await phrases.addPhrase(PhraseContent(text: "", language: .english))
    }
    let added = try await phrases.addPhrase(LocalDataFixtures.englishContent)
    #expect(added.id == LocalDataFixtures.phraseID(1))
  }

  @Test func disabledHistoryValidatesDraftBeforeRefusing() async throws {
    let fakes = LocalDataFakes.make(settings: LocalDataFixtures.historyDisabledSettings)
    let history: any HistoryRepository = fakes.history
    await expectRepositoryError(.emptyText) {
      try await history.appendHistoryEntry(
        HistoryDraft(text: " ", language: .english, source: .text))
    }
    #expect(await fakes.history.disabledAppendCount == 0)

    let refused = try await history.appendHistoryEntry(
      HistoryDraft(text: "Valid but off", language: .english, source: .text))
    #expect(refused == .historyDisabled)
    #expect(await fakes.history.disabledAppendCount == 1)
    #expect(await fakes.history.storedTexts().isEmpty)
  }

  @Test func verbatimTextIsStoredExactlyAsAuthored() async throws {
    // FR-099: surrounding whitespace is kept, never trimmed or rewritten.
    let fakes = LocalDataFakes.make()
    let phrases: any PhraseRepository = fakes.phrases
    let added = try await phrases.addPhrase(
      PhraseContent(text: "  keep my spaces  ", language: .english, tags: ["  spaced  "]))
    #expect(added.text == "  keep my spaces  ")
    #expect(added.tags == ["  spaced  "])

    let history: any HistoryRepository = fakes.history
    let recorded = try await history.appendHistoryEntry(
      HistoryDraft(text: "  keep my spaces  ", language: .english, source: .text))
    #expect(recorded.entry?.text == "  keep my spaces  ")
  }

  @Test func saveUtteranceAsPhraseThroughProtocol() async throws {
    let fakes = LocalDataFakes.make()
    let phrases: any PhraseRepository = fakes.phrases
    let history: any HistoryRepository = fakes.history

    let appended = try await history.appendHistoryEntry(
      HistoryDraft(text: "Preciso de ajuda.", language: .brazilianPortuguese, source: .speech))
    let entry = try #require(appended.entry)
    let saved = try await phrases.savePhrase(from: entry)
    #expect(saved.source == .savedFromUtterance)
    #expect(saved.text == entry.text)
    #expect(saved.language == .brazilianPortuguese)
    #expect(!saved.isFavorite)
    // The utterance stays in history.
    #expect(try await history.allHistoryEntries().map(\.text) == ["Preciso de ajuda."])
  }

  @Test func historyLifecycleThroughProtocol() async throws {
    let fakes = LocalDataFakes.make()
    let history: any HistoryRepository = fakes.history
    for draft in LocalDataFixtures.historyDrafts {
      _ = try await history.appendHistoryEntry(draft)
    }
    #expect(
      try await history.allHistoryEntries().map(\.text) == [
        "Água, por favor.", "Você pode repetir, por favor?", "Hello!",
      ])
    #expect(try await history.searchHistory("voce").count == 1)
    #expect(try await history.searchHistory("").count == 3)

    let entries = try await history.allHistoryEntries()
    try await history.deleteHistoryEntry(id: entries[0].id)
    #expect(try await history.allHistoryEntries().count == 2)
    await expectRepositoryError(.notFound(id: entries[0].id)) {
      try await history.deleteHistoryEntry(id: entries[0].id)
    }
  }

  @Test func retentionLimitDropsOldestInSameWrite() async throws {
    let fakes = LocalDataFakes.make(retentionLimit: 3)
    let history: any HistoryRepository = fakes.history
    #expect(history.historyRetentionLimit == 3)
    for index in 1...5 {
      _ = try await history.appendHistoryEntry(
        HistoryDraft(text: "Utterance \(index)", language: .english, source: .text))
    }
    #expect(
      try await history.allHistoryEntries().map(\.text)
        == ["Utterance 5", "Utterance 4", "Utterance 3"])
  }

  @Test func disabledHistoryStoresNoTextAnywhere() async throws {
    let fakes = LocalDataFakes.make()
    let history: any HistoryRepository = fakes.history
    let settings: any SettingsRepository = fakes.settings

    _ = try await history.appendHistoryEntry(
      HistoryDraft(text: "Before off", language: .english, source: .text))
    _ = try await settings.setHistoryEnabled(false)

    let secret = "Must never be persisted"
    let refused = try await history.appendHistoryEntry(
      HistoryDraft(text: secret, language: .english, source: .speech))
    #expect(refused == .historyDisabled)

    // No-text guarantee, inspected three ways: stored texts, search, and
    // a whole-store snapshot.
    #expect(await fakes.history.storedTexts() == ["Before off"])
    #expect(try await history.searchHistory(secret).isEmpty)
    #expect(try await history.searchHistory("persisted").isEmpty)
    let snapshot = try await LocalDataSnapshot.capture(
      phrases: fakes.phrases, history: fakes.history, settings: fakes.settings)
    let snapshotText = String(decoding: try snapshot.encodedData(), as: UTF8.self)
    #expect(!snapshotText.contains(secret))
    #expect(!snapshotText.contains("Must never"))

    // Reads, deletes and clears keep working while off.
    let existing = try await history.allHistoryEntries()
    try await history.deleteHistoryEntry(id: existing[0].id)
    #expect(try await history.allHistoryEntries().isEmpty)

    // Re-enabling starts clean: nothing from the off period appears.
    _ = try await settings.setHistoryEnabled(true)
    #expect(try await history.allHistoryEntries().isEmpty)
    _ = try await history.appendHistoryEntry(
      HistoryDraft(text: "After on", language: .english, source: .text))
    #expect(await fakes.history.storedTexts() == ["After on"])
  }

  @Test func settingsPersistAcrossFakeRelaunchViaSnapshot() async throws {
    let fakes = LocalDataFakes.make()
    let settings: any SettingsRepository = fakes.settings
    _ = try await settings.setHistoryEnabled(false)
    _ = try await settings.setProfileBasics(LocalDataFixtures.namedProfile)

    let snapshot = try await LocalDataSnapshot.capture(
      phrases: fakes.phrases, history: fakes.history, settings: fakes.settings)
    let relaunched = LocalDataFakes.make(from: snapshot)
    #expect(try await relaunched.settings.settings() == snapshot.settings)
    #expect(try await relaunched.settings.isHistoryEnabled() == false)
    #expect(
      try await relaunched.settings.profileBasics() == LocalDataFixtures.namedProfile)

    // The relaunched history fake honors the relaunched (off) switch.
    let result = try await relaunched.history.appendHistoryEntry(
      HistoryDraft(text: "Off after relaunch", language: .english, source: .text))
    #expect(result == .historyDisabled)
    #expect(await relaunched.history.storedTexts().isEmpty)
  }

  @Test func emptyStoresListAsEmptyNotError() async throws {
    let fakes = LocalDataFakes.make()
    #expect(try await fakes.phrases.allPhrases().isEmpty)
    #expect(try await fakes.phrases.searchPhrases("anything").isEmpty)
    #expect(try await fakes.history.allHistoryEntries().isEmpty)
    #expect(try await fakes.history.searchHistory("anything").isEmpty)
  }

  @Test func multiplePendingUndoTokensRestoreIndependently() async throws {
    let fakes = LocalDataFakes.make(phrases: LocalDataFixtures.starterPhrases)
    let phrases: any PhraseRepository = fakes.phrases
    let first = LocalDataFixtures.starterPhrases[0]
    let third = LocalDataFixtures.starterPhrases[2]

    let firstDeletion = try await phrases.deletePhrase(id: first.id)
    let thirdDeletion = try await phrases.deletePhrase(id: third.id)
    #expect(await fakes.phrases.pendingUndoCount == 2)
    #expect(try await phrases.allPhrases().count == 2)

    // Undo out of deletion order: each token restores exactly its phrase.
    _ = try await phrases.undoPhraseDeletion(thirdDeletion)
    _ = try await phrases.undoPhraseDeletion(firstDeletion)
    #expect(try await phrases.allPhrases() == LocalDataFixtures.starterPhrases)
  }
}
