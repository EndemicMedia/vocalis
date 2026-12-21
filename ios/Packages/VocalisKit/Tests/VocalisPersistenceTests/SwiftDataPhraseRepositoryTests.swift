import Foundation
import SwiftData
import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisPersistence

@Suite("SwiftDataRepository phrases")
struct SwiftDataPhraseRepositoryTests {
  @Test func addStoresVerbatimAndListsInInsertionOrder() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)

    let english = try await repository.addPhrase(
      PhraseContent(text: "  Hello, friend!  ", language: .english, tags: ["greeting", " polite "])
    )
    let portuguese = try await repository.addPhrase(
      LocalDataFixtures.portugueseContent,
      source: .seeded,
      isFavorite: true
    )

    #expect(english.text == "  Hello, friend!  ")
    #expect(english.tags == ["greeting", " polite "])
    #expect(english.source == .authored)
    #expect(!english.isFavorite)
    #expect(english.createdAt == english.updatedAt)
    #expect(portuguese.source == .seeded)
    #expect(portuguese.isFavorite)

    let all = try await repository.allPhrases()
    #expect(all == [english, portuguese])
  }

  @Test func searchMatchesTextAndTagsIgnoringCaseAndDiacritics() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let portuguese = try await repository.addPhrase(LocalDataFixtures.portugueseContent)
    let english = try await repository.addPhrase(LocalDataFixtures.englishContent)

    let voce = try await repository.searchPhrases("voce")
    #expect(voce == [portuguese])
    let conversa = try await repository.searchPhrases("CONVERSA")
    #expect(conversa == [portuguese])
    let moment = try await repository.searchPhrases("moment")
    #expect(moment == [english])
    let missing = try await repository.searchPhrases("missing")
    #expect(missing == [])
    let everything = try await repository.searchPhrases("   ")
    #expect(everything == [portuguese, english])
  }

  @Test func favoritesAndLanguageFiltersNarrowTheList() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let english = try await repository.addPhrase(LocalDataFixtures.englishContent)
    let portuguese = try await repository.addPhrase(
      LocalDataFixtures.portugueseContent,
      source: .authored,
      isFavorite: true
    )

    let favorites = try await repository.favoritePhrases()
    #expect(favorites == [portuguese])
    let englishOnly = try await repository.phrases(matching: PhraseFilter(language: .english))
    #expect(englishOnly == [english])
    let favoriteEnglish = try await repository.phrases(
      matching: PhraseFilter(favoritesOnly: true, language: .english))
    #expect(favoriteEnglish == [])
  }

  @Test func updateKeepsIdentityAndNoOpPreservesUpdatedAt() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let added = try await repository.addPhrase(
      LocalDataFixtures.englishContent,
      source: .seeded,
      isFavorite: true
    )
    let savesAfterAdd = probe.saveCount

    let content = PhraseContent(
      text: "Edited text",
      language: .brazilianPortuguese,
      tags: ["edited"]
    )
    let updated = try await repository.updatePhrase(id: added.id, with: content)
    #expect(updated.id == added.id)
    #expect(updated.source == added.source)
    #expect(updated.isFavorite == added.isFavorite)
    #expect(updated.createdAt == added.createdAt)
    #expect(updated.updatedAt > added.updatedAt)
    #expect(updated.content == content)
    #expect(probe.saveCount == savesAfterAdd + 1)

    let unchanged = try await repository.updatePhrase(id: added.id, with: updated.content)
    #expect(unchanged == updated)
    #expect(probe.saveCount == savesAfterAdd + 1)
  }

  @Test func favoriteToggleChangesFlagAndIsANoOpWhenUnchanged() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let probe = TestStoreProbe()
    let repository = makeRepository(container: container, probe: probe)
    let added = try await repository.addPhrase(LocalDataFixtures.englishContent)

    let favorite = try await repository.favoritePhrase(id: added.id)
    #expect(favorite.isFavorite)
    #expect(favorite.updatedAt > added.updatedAt)
    let savesAfterToggle = probe.saveCount

    let again = try await repository.setFavorite(true, forPhraseID: added.id)
    #expect(again == favorite)
    #expect(probe.saveCount == savesAfterToggle)

    let unfavorited = try await repository.unfavoritePhrase(id: added.id)
    #expect(!unfavorited.isFavorite)
    #expect(probe.saveCount == savesAfterToggle + 1)
  }

  @Test func deleteThenUndoRestoresSameSnapshotAndListPosition() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let first = try await repository.addPhrase(LocalDataFixtures.englishContent)
    let second = try await repository.addPhrase(LocalDataFixtures.portugueseContent)

    let deletion = try await repository.deletePhrase(id: first.id)
    #expect(deletion.phrase == first)
    let remaining = try await repository.allPhrases()
    #expect(remaining == [second])

    let restored = try await repository.undoPhraseDeletion(deletion)
    #expect(restored == first)
    let restoredList = try await repository.allPhrases()
    #expect(restoredList == [first, second])

    await expectError(.undoUnavailable) {
      try await repository.undoPhraseDeletion(deletion)
    }
  }

  @Test func undoTokenIsRejectedByAnotherRepositoryInstance() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let firstInstance = makeRepository(container: container)
    let secondInstance = makeRepository(container: container)
    let phrase = try await firstInstance.addPhrase(LocalDataFixtures.englishContent)
    let deletion = try await firstInstance.deletePhrase(id: phrase.id)

    await expectError(.undoUnavailable) {
      try await secondInstance.undoPhraseDeletion(deletion)
    }
    await expectError(.undoUnavailable) {
      try await firstInstance.undoPhraseDeletion(
        PhraseDeletion(id: UUID(), phrase: deletion.phrase))
    }
  }

  @Test func validationRejectsInvalidContentWithoutWriting() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let tooLong = String(repeating: "a", count: ContentLimits.maximumTextLength + 1)

    await expectError(.emptyText) {
      try await repository.addPhrase(PhraseContent(text: "", language: .english))
    }
    await expectError(.emptyText) {
      try await repository.addPhrase(PhraseContent(text: " \n\t ", language: .english))
    }
    await expectError(.textTooLong(limit: ContentLimits.maximumTextLength)) {
      try await repository.addPhrase(PhraseContent(text: tooLong, language: .english))
    }
    await expectError(.emptyTag) {
      try await repository.addPhrase(
        PhraseContent(text: "Fine", language: .english, tags: ["ok", "  "]))
    }
    #expect(try storedPhraseCount(in: container) == 0)
  }

  @Test func missingIDsReportNotFound() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let missing = UUID()
    let content = PhraseContent(text: "Fine", language: .english)

    await expectError(.notFound(id: missing)) {
      try await repository.updatePhrase(id: missing, with: content)
    }
    await expectError(.notFound(id: missing)) {
      try await repository.setFavorite(true, forPhraseID: missing)
    }
    await expectError(.notFound(id: missing)) {
      try await repository.deletePhrase(id: missing)
    }
  }

  @Test func savesUtteranceAsPhraseAndKeepsHistoryEntry() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let repository = makeRepository(container: container)
    let draft = HistoryDraft(
      text: "Você pode repetir, por favor?",
      language: .brazilianPortuguese,
      source: .speech
    )
    let result = try await repository.appendHistoryEntry(draft)
    let entry = try #require(result.entry)

    let phrase = try await repository.savePhrase(from: entry, isFavorite: true)
    #expect(phrase.text == entry.text)
    #expect(phrase.language == entry.language)
    #expect(phrase.source == .savedFromUtterance)
    #expect(phrase.isFavorite)
    let history = try await repository.allHistoryEntries()
    #expect(history == [entry])
  }

  @Test func damagedRowSurfacesAsCorruptedStore() async throws {
    let container = try PersistenceStoreFactory.makeInMemoryContainer()
    let context = ModelContext(container)
    let record = VocalisSchemaV1.PhraseRecord(item: LocalDataFixtures.starterPhrases[0])
    record.languageRaw = "not a language"
    context.insert(record)
    try context.save()
    let repository = makeRepository(container: container)

    await expectError(.storeCorrupted) {
      try await repository.allPhrases()
    }
  }
}
