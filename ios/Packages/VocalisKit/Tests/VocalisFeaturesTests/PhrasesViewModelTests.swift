import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisTestSupport

@testable import VocalisFeatures

/// View-model tests of the phrases screen against the V2-T01 fake
/// repository. Every mutation goes through ``FakePhraseRepository``, so the
/// screen is exercised against the frozen contract only (V2-T08).
@Suite("PhrasesViewModel")
@MainActor
struct PhrasesViewModelTests {
  private func makeViewModel(
    phrases: [PhraseItem] = LocalDataFixtures.starterPhrases
  ) -> (PhrasesViewModel, FakePhraseRepository) {
    let repository = FakePhraseRepository(phrases: phrases)
    return (PhrasesViewModel(repository: repository), repository)
  }

  // MARK: List

  @Test func loadGroupsFavoritesAndOtherPhrasesInRepositoryOrder() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
    #expect(
      viewModel.favoritePhrases.map(\.id) == [
        LocalDataFixtures.fixtureID(1), LocalDataFixtures.fixtureID(3),
      ])
    #expect(
      viewModel.otherPhrases.map(\.id) == [
        LocalDataFixtures.fixtureID(2), LocalDataFixtures.fixtureID(4),
      ])
    #expect(!viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
    #expect(viewModel.error == nil)
    #expect(viewModel.hasLoaded)
  }

  @Test func emptyBankShowsEmptyStateNotNoResults() async {
    let (viewModel, _) = makeViewModel(phrases: [])
    await viewModel.load()
    #expect(viewModel.phrases.isEmpty)
    #expect(viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
  }

  // MARK: Search

  @Test func searchMatchesTextIgnoringCaseAndDiacritics() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.search("AGUA")
    #expect(viewModel.phrases.map(\.text) == ["Água, por favor."])
    await viewModel.search("hello")
    #expect(viewModel.phrases.map(\.text) == ["Hello!"])
  }

  @Test func searchMatchesTags() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.search("saudacao")
    #expect(viewModel.phrases.map(\.id) == [LocalDataFixtures.fixtureID(3)])
    await viewModel.search("greeting")
    #expect(viewModel.phrases.map(\.id) == [LocalDataFixtures.fixtureID(1)])
  }

  @Test func searchTrimsInputAndClearingRestoresEveryPhrase() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.search("  água  ")
    #expect(viewModel.isSearching)
    #expect(viewModel.phrases.count == 1)
    await viewModel.clearSearch()
    #expect(!viewModel.isSearching)
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
  }

  @Test func searchWithoutMatchesShowsNoResultsNotEmpty() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.search("zzzz no match")
    #expect(viewModel.phrases.isEmpty)
    #expect(viewModel.showsNoResultsState)
    #expect(!viewModel.showsEmptyState)
  }

  // MARK: Load races

  @Test func olderSlowerLoadCannotOverwriteNewerResults() async {
    let older = LocalDataFixtures.starterPhrases[0]
    let newer = LocalDataFixtures.starterPhrases[1]
    let repository = ScriptedDelayPhraseRepository(
      phrasesByQuery: ["older": [older], "newer": [newer]],
      heldQuery: "older"
    )
    let viewModel = PhrasesViewModel(repository: repository)

    viewModel.searchText = "older"
    let olderLoad = Task { await viewModel.load() }
    await repository.waitUntilHeldLoadStarts()

    viewModel.searchText = "newer"
    await viewModel.load()
    #expect(viewModel.phrases == [newer])

    // The older load finishes last; its result must be dropped.
    await repository.releaseHeldLoadResult()
    await olderLoad.value
    #expect(viewModel.phrases == [newer])
    #expect(!viewModel.isLoading)
  }

  @Test func failedLoadDoesNotMarkLoadedOrShowEmptyState() async {
    let repository = ScriptedDelayPhraseRepository(
      errorsByQuery: ["fail": .storageFailure],
      heldQuery: "never held"
    )
    let viewModel = PhrasesViewModel(repository: repository)
    await viewModel.search("fail")
    #expect(viewModel.error == .storageFailure)
    #expect(!viewModel.hasLoaded)
    #expect(!viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
    #expect(!viewModel.isLoading)
  }

  @Test func searchKeepsFavoriteGroupingWithinResults() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.search("o")  // every starter phrase contains "o"
    #expect(viewModel.phrases.count == LocalDataFixtures.starterPhrases.count)
    #expect(
      viewModel.favoritePhrases.count + viewModel.otherPhrases.count
        == viewModel.phrases.count)
  }

  // MARK: Add

  @Test func addStoresPhraseAndReloadsWithAuthoredSource() async {
    let (viewModel, repository) = makeViewModel()
    let added = await viewModel.addPhrase(
      PhraseContent(text: "Please repeat that.", language: .english, tags: ["needs"]))
    #expect(added?.id == LocalDataFixtures.phraseID(1))
    #expect(added?.source == .authored)
    #expect(added?.isFavorite == false)
    #expect(viewModel.phrases.last?.id == added?.id)
    #expect(await repository.storedPhrases().count == 5)
    #expect(viewModel.error == nil)
  }

  @Test func addAsFavoriteAppearsInFavoritesSection() async throws {
    let (viewModel, _) = makeViewModel(phrases: [])
    let added = await viewModel.addPhrase(
      LocalDataFixtures.portugueseContent, isFavorite: true)
    let addedID = try #require(added?.id)
    #expect(viewModel.favoritePhrases.map(\.id) == [addedID])
    #expect(viewModel.otherPhrases.isEmpty)
    #expect(!viewModel.showsEmptyState)
  }

  @Test func addKeepsTextExactlyAsAuthored() async {
    let (viewModel, _) = makeViewModel(phrases: [])
    let added = await viewModel.addPhrase(
      PhraseContent(text: "  spaced out  ", language: .english))
    #expect(added?.text == "  spaced out  ")
    #expect(viewModel.phrases.first?.text == "  spaced out  ")
  }

  @Test func addRejectsEmptyTextAndWritesNothing() async {
    let (viewModel, repository) = makeViewModel()
    await viewModel.load()
    let added = await viewModel.addPhrase(PhraseContent(text: "   ", language: .english))
    #expect(added == nil)
    #expect(viewModel.error == .emptyText)
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
    #expect(await repository.storedPhrases() == LocalDataFixtures.starterPhrases)
  }

  @Test func addRejectsTooLongText() async {
    let (viewModel, repository) = makeViewModel(phrases: [])
    let tooLong = String(repeating: "a", count: ContentLimits.maximumTextLength + 1)
    let added = await viewModel.addPhrase(PhraseContent(text: tooLong, language: .english))
    #expect(added == nil)
    #expect(viewModel.error == .textTooLong(limit: ContentLimits.maximumTextLength))
    #expect(await repository.storedPhrases().isEmpty)
  }

  // MARK: Edit

  @Test func editChangesContentKeepsIDFavoriteSourceAndCreatedAt() async throws {
    let (viewModel, repository) = makeViewModel()
    let original = LocalDataFixtures.starterPhrases[1]
    let updated = await viewModel.updatePhrase(
      id: original.id,
      with: PhraseContent(
        text: "Yes, thank you very much.", language: .english, tags: ["reply", "thanks"]))
    let updatedItem = try #require(updated)
    #expect(updatedItem.id == original.id)
    #expect(updatedItem.text == "Yes, thank you very much.")
    #expect(updatedItem.tags == ["reply", "thanks"])
    #expect(updatedItem.isFavorite == original.isFavorite)
    #expect(updatedItem.source == original.source)
    #expect(updatedItem.createdAt == original.createdAt)
    #expect(updatedItem.updatedAt > original.updatedAt)
    #expect(viewModel.phrases.map(\.id) == LocalDataFixtures.starterPhrases.map(\.id))
    #expect(await repository.storedPhrases().contains(updatedItem))
  }

  @Test func editRejectsEmptyTextAndKeepsStoredPhrase() async {
    let (viewModel, repository) = makeViewModel()
    let original = LocalDataFixtures.starterPhrases[0]
    let updated = await viewModel.updatePhrase(
      id: original.id, with: PhraseContent(text: "", language: .english))
    #expect(updated == nil)
    #expect(viewModel.error == .emptyText)
    #expect(await repository.storedPhrases().contains(original))
  }

  @Test func editMissingPhraseReportsNotFound() async {
    let (viewModel, _) = makeViewModel()
    let missing = LocalDataFixtures.fixtureID(99)
    let updated = await viewModel.updatePhrase(
      id: missing, with: PhraseContent(text: "Hello", language: .english))
    #expect(updated == nil)
    #expect(viewModel.error == .notFound(id: missing))
  }

  // MARK: Favorite

  @Test func toggleFavoriteMovesPhraseBetweenSections() async throws {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    let phrase = LocalDataFixtures.starterPhrases[1]
    let toggled = try #require(await viewModel.toggleFavorite(phrase))
    #expect(toggled.isFavorite)
    #expect(
      viewModel.favoritePhrases.map(\.id) == [
        LocalDataFixtures.fixtureID(1), LocalDataFixtures.fixtureID(2),
        LocalDataFixtures.fixtureID(3),
      ])
    #expect(viewModel.otherPhrases.map(\.id) == [LocalDataFixtures.fixtureID(4)])
    // Toggling back restores the original grouping.
    _ = await viewModel.toggleFavorite(toggled)
    #expect(
      viewModel.favoritePhrases.map(\.id) == [
        LocalDataFixtures.fixtureID(1), LocalDataFixtures.fixtureID(3),
      ])
    #expect(
      viewModel.otherPhrases.map(\.id) == [
        LocalDataFixtures.fixtureID(2), LocalDataFixtures.fixtureID(4),
      ])
  }

  @Test func setFavoriteMissingPhraseReportsNotFound() async {
    let (viewModel, _) = makeViewModel()
    let missing = LocalDataFixtures.fixtureID(42)
    let result = await viewModel.setFavorite(true, forPhraseID: missing)
    #expect(result == nil)
    #expect(viewModel.error == .notFound(id: missing))
  }

  // MARK: Delete, confirmation, undo

  @Test func requestingDeleteOnlyMarksConfirmationUntilCancelled() async {
    let (viewModel, repository) = makeViewModel()
    await viewModel.load()
    let phrase = LocalDataFixtures.starterPhrases[2]
    viewModel.requestDelete(phrase)
    #expect(viewModel.phrasePendingDeletion == phrase)
    viewModel.cancelDelete()
    #expect(viewModel.phrasePendingDeletion == nil)
    #expect(await repository.storedPhrases() == LocalDataFixtures.starterPhrases)
    #expect(!viewModel.showsUndoBar)
  }

  @Test func confirmedDeleteRemovesPhraseAndOffersUndo() async throws {
    let (viewModel, repository) = makeViewModel()
    await viewModel.load()
    let phrase = LocalDataFixtures.starterPhrases[1]
    viewModel.requestDelete(phrase)
    let deletion = try #require(await viewModel.confirmPendingDeletion())
    #expect(deletion.phrase == phrase)
    #expect(viewModel.phrasePendingDeletion == nil)
    #expect(viewModel.pendingUndoPhrase == phrase)
    #expect(viewModel.showsUndoBar)
    #expect(!viewModel.phrases.contains(phrase))
    #expect(await repository.storedPhrases().contains(phrase) == false)
  }

  @Test func undoRestoresDeletedPhraseExactlyOnceInPlace() async throws {
    let (viewModel, repository) = makeViewModel()
    await viewModel.load()
    let phrase = LocalDataFixtures.starterPhrases[1]
    _ = await viewModel.deletePhrase(id: phrase.id)
    let restored = try #require(await viewModel.undoLastDeletion())
    #expect(restored == phrase)
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
    #expect(viewModel.pendingUndo == nil)
    #expect(!viewModel.showsUndoBar)
    #expect(await repository.storedPhrases() == LocalDataFixtures.starterPhrases)
    // The token worked once: a second undo does nothing.
    let second = await viewModel.undoLastDeletion()
    #expect(second == nil)
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
  }

  @Test func dismissingUndoMakesDeletionFinalForThisScreen() async {
    let (viewModel, repository) = makeViewModel()
    await viewModel.load()
    let phrase = LocalDataFixtures.starterPhrases[0]
    _ = await viewModel.deletePhrase(id: phrase.id)
    viewModel.dismissUndo()
    #expect(!viewModel.showsUndoBar)
    let restored = await viewModel.undoLastDeletion()
    #expect(restored == nil)
    #expect(await repository.storedPhrases().contains(phrase) == false)
  }

  @Test func deletingMissingPhraseReportsNotFoundWithoutUndo() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    let missing = LocalDataFixtures.fixtureID(77)
    let deletion = await viewModel.deletePhrase(id: missing)
    #expect(deletion == nil)
    #expect(viewModel.error == .notFound(id: missing))
    #expect(!viewModel.showsUndoBar)
    #expect(viewModel.phrases == LocalDataFixtures.starterPhrases)
  }

  @Test func deletingAFavoriteRemovesItFromFavoritesSection() async {
    let (viewModel, _) = makeViewModel()
    await viewModel.load()
    _ = await viewModel.deletePhrase(id: LocalDataFixtures.fixtureID(1))
    #expect(viewModel.favoritePhrases.map(\.id) == [LocalDataFixtures.fixtureID(3)])
  }

  // MARK: Form draft and row content

  @Test func formDraftPrefillsFromPhraseAndRoundTripsContent() {
    let phrase = LocalDataFixtures.starterPhrases[2]
    let draft = PhraseFormDraft(phrase: phrase)
    #expect(draft.text == phrase.text)
    #expect(draft.language == phrase.language)
    #expect(draft.isFavorite == phrase.isFavorite)
    #expect(draft.content == phrase.content)
  }

  @Test func tagTextParsingSplitsOnCommasAndDropsEmptySegments() {
    #expect(PhraseFormDraft.tags(fromTagsText: "greeting, needs") == ["greeting", "needs"])
    #expect(PhraseFormDraft.tags(fromTagsText: " a ,,b, ") == ["a", "b"])
    #expect(PhraseFormDraft.tags(fromTagsText: "") == [])
    #expect(PhraseFormDraft.tagsText(from: ["a", "b"]) == "a, b")
  }

  @Test func addFromDraftUsesDraftFavoriteFlag() async throws {
    let (viewModel, _) = makeViewModel(phrases: [])
    let draft = PhraseFormDraft(
      text: "Obrigado!", language: .brazilianPortuguese, tagsText: "reply", isFavorite: true)
    let added = try #require(await viewModel.addPhrase(from: draft))
    #expect(added.text == draft.text)
    #expect(added.tags == ["reply"])
    #expect(added.isFavorite)
  }

  @Test func rowContentCarriesVerbatimTextLabelsAndStableIdentifiers() {
    let phrase = LocalDataFixtures.starterPhrases[0]
    let strings = PhrasesStrings(localeIdentifier: "en")
    let content = PhraseRowContent(phrase: phrase, strings: strings)
    #expect(content.text == phrase.text)
    #expect(content.tagsText == "greeting")
    #expect(content.favoriteActionLabel == strings.favoriteRemoveAction)
    #expect(content.favoriteSystemImage == "star.fill")
    #expect(content.rowIdentifier == PhrasesAccessibilityID.row(phrase: phrase))
    #expect(content.favoriteIdentifier == PhrasesAccessibilityID.favorite(phrase: phrase))
    #expect(content.editIdentifier == PhrasesAccessibilityID.edit(phrase: phrase))
    #expect(content.deleteIdentifier == PhrasesAccessibilityID.delete(phrase: phrase))
    #expect(content.speakIdentifier == PhrasesAccessibilityID.speak(phrase: phrase))
    #expect(content.speakHint == PhraseSpeakStrings(localeIdentifier: "en").speakHint)
    #expect(content.editLabel == strings.editAction)
    #expect(content.deleteLabel == strings.deleteAction)
  }

  @Test func rowContentForNonFavoriteOffersAddingFavorite() {
    let phrase = LocalDataFixtures.starterPhrases[1]
    let strings = PhrasesStrings(localeIdentifier: "pt-BR")
    let content = PhraseRowContent(phrase: phrase, strings: strings)
    #expect(content.favoriteActionLabel == strings.favoriteAddAction)
    #expect(content.favoriteActionLabel == "Adicionar aos favoritos")
    #expect(content.favoriteSystemImage == "star")
  }

  @Test func groupsAreFavoritesThenTagsThenAll() {
    let phrases = LocalDataFixtures.starterPhrases
    let groups = PhraseGroup.groups(for: phrases)
    #expect(groups.first == .favorites)
    #expect(groups.last == .all)
    #expect(groups.contains(.tag("greeting")))
    let favorites = phrases.filter { PhraseGroup.favorites.contains($0) }
    let everything = phrases.filter { PhraseGroup.all.contains($0) }
    #expect(favorites.allSatisfy { $0.isFavorite })
    #expect(everything == phrases)
  }

  @Test func phraseViewsBuild() {
    let repository = FakePhraseRepository(phrases: LocalDataFixtures.starterPhrases)
    let tts = FakeTTSService()
    let voiceCatalog = FakeTTSVoiceCatalog(voices: TTSFixtures.allVoices)
    _ = PhrasesView(repository: repository)
    _ = PhrasesView(
      viewModel: PhrasesViewModel(repository: repository),
      strings: PhrasesStrings(localeIdentifier: "pt-BR"),
      screenIdentifier: ShellAccessibilityID.screen(.phrases)
    )
    _ = PhrasesView(repository: repository, ttsService: tts, voiceCatalog: voiceCatalog)
    _ = PhraseRowView(
      phrase: LocalDataFixtures.starterPhrases[0],
      onToggleFavorite: {}, onEdit: {}, onDelete: {})
    _ = PhraseRowView(
      phrase: LocalDataFixtures.starterPhrases[0],
      onToggleFavorite: {}, onEdit: {}, onDelete: {}, onSpeak: {})
    _ = PhraseRowView(
      phrase: LocalDataFixtures.starterPhrases[0],
      onToggleFavorite: {}, onEdit: {}, onDelete: {}, isEditing: true, isSpeaking: true)
    _ = SpeakingCapsule(
      viewModel: PhraseSpeakViewModel(ttsService: tts, voiceCatalog: voiceCatalog),
      strings: PhraseSpeakStrings(localeIdentifier: "pt-BR"),
      onShowLarge: { _ in }
    )
    _ = PhraseFormView(
      title: "Add phrase",
      initialDraft: PhraseFormDraft(language: .english),
      showsFavoriteToggle: true
    ) { _ in true }
  }
}

/// Repository whose loads are scripted: the load for `heldQuery` waits until
/// the test releases it, so an older load can be made to finish after a
/// newer one. Other queries answer at once from `phrasesByQuery` or throw
/// `errorsByQuery`. Stands in for a slow real repository (V2-T08 race fix).
private actor ScriptedDelayPhraseRepository: PhraseRepository {
  nonisolated var origin: ServiceOrigin { .fake }

  private let storage = FakePhraseRepository()
  private let phrasesByQuery: [String: [PhraseItem]]
  private let errorsByQuery: [String: RepositoryError]
  private let heldQuery: String
  private var didHoldQuery = false
  private var heldLoadStarted: CheckedContinuation<Void, Never>?
  private var releaseHeldLoad: CheckedContinuation<Void, Never>?

  init(
    phrasesByQuery: [String: [PhraseItem]] = [:],
    errorsByQuery: [String: RepositoryError] = [:],
    heldQuery: String
  ) {
    self.phrasesByQuery = phrasesByQuery
    self.errorsByQuery = errorsByQuery
    self.heldQuery = heldQuery
  }

  func phrases(matching filter: PhraseFilter) async throws(RepositoryError) -> [PhraseItem] {
    let query = filter.query.text
    if query == heldQuery && !didHoldQuery {
      didHoldQuery = true
      heldLoadStarted?.resume()
      heldLoadStarted = nil
      await withCheckedContinuation { releaseHeldLoad = $0 }
    }
    if let error = errorsByQuery[query] {
      throw error
    }
    return phrasesByQuery[query] ?? []
  }

  /// Suspends until the held load reached the repository.
  func waitUntilHeldLoadStarts() async {
    guard !didHoldQuery else { return }
    await withCheckedContinuation { heldLoadStarted = $0 }
  }

  /// Lets the held load return its (now stale) result.
  func releaseHeldLoadResult() {
    releaseHeldLoad?.resume()
    releaseHeldLoad = nil
  }

  // The remaining contract calls go to the standard fake; these tests only load.

  @discardableResult
  func addPhrase(
    _ content: PhraseContent,
    source: PhraseSource,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem {
    try await storage.addPhrase(content, source: source, isFavorite: isFavorite)
  }

  @discardableResult
  func updatePhrase(id: UUID, with content: PhraseContent) async throws(RepositoryError)
    -> PhraseItem
  {
    try await storage.updatePhrase(id: id, with: content)
  }

  @discardableResult
  func setFavorite(_ isFavorite: Bool, forPhraseID id: UUID) async throws(RepositoryError)
    -> PhraseItem
  {
    try await storage.setFavorite(isFavorite, forPhraseID: id)
  }

  @discardableResult
  func deletePhrase(id: UUID) async throws(RepositoryError) -> PhraseDeletion {
    try await storage.deletePhrase(id: id)
  }

  @discardableResult
  func undoPhraseDeletion(_ deletion: PhraseDeletion) async throws(RepositoryError) -> PhraseItem {
    try await storage.undoPhraseDeletion(deletion)
  }
}
