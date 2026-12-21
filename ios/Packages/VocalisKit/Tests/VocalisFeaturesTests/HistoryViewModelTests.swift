import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

/// View-model tests of the history screen against the V2-T01 fake
/// repositories. Every mutation goes through ``FakeHistoryRepository`` and
/// ``FakeSettingsRepository``, so the screen is exercised against the frozen
/// contracts only (V2-T09).
@Suite("HistoryViewModel")
@MainActor
struct HistoryViewModelTests {
  private func makeViewModel(
    entries: [HistoryEntry] = [],
    isHistoryEnabled: Bool = true
  ) -> (HistoryViewModel, FakeHistoryRepository, FakeSettingsRepository) {
    let profile = LocalDataFixtures.defaultSettings.profile
    let settings = FakeSettingsRepository(
      settings: AppSettings(isHistoryEnabled: isHistoryEnabled, profile: profile))
    let history = FakeHistoryRepository(settings: settings, entries: entries)
    return (
      HistoryViewModel(historyRepository: history, settingsRepository: settings),
      history,
      settings
    )
  }

  /// View model with the V3 row-action services, over in-memory fakes.
  private func makeActionViewModel(
    entries: [HistoryEntry] = [],
    isHistoryEnabled: Bool = true
  ) -> (HistoryViewModel, FakeHistoryRepository, FakePhraseRepository, FakeTTSService) {
    let profile = LocalDataFixtures.defaultSettings.profile
    let settings = FakeSettingsRepository(
      settings: AppSettings(isHistoryEnabled: isHistoryEnabled, profile: profile))
    let history = FakeHistoryRepository(settings: settings, entries: entries)
    let phrases = FakePhraseRepository(phrases: [])
    let tts = FakeTTSService()
    return (
      HistoryViewModel(
        historyRepository: history,
        settingsRepository: settings,
        ttsService: tts,
        phraseRepository: phrases
      ),
      history,
      phrases,
      tts
    )
  }

  // MARK: List

  @Test func loadListsEntriesNewestFirst() async {
    let (viewModel, _, _) = makeViewModel(entries: [
      HistoryEntryFixtures.entry(1, "oldest"),
      HistoryEntryFixtures.entry(3, "newest"),
      HistoryEntryFixtures.entry(2, "middle"),
    ])
    await viewModel.load()
    #expect(viewModel.entries.map(\.text) == ["newest", "middle", "oldest"])
    #expect(viewModel.isHistoryEnabled)
    #expect(viewModel.hasLoaded)
    #expect(viewModel.error == nil)
    #expect(!viewModel.showsEmptyState)
    #expect(!viewModel.showsDisabledBanner)
  }

  @Test func emptyHistoryShowsEmptyStateNotEmptyOrDisabled() async {
    let (viewModel, _, _) = makeViewModel()
    await viewModel.load()
    #expect(viewModel.entries.isEmpty)
    #expect(viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
    #expect(!viewModel.showsDisabledState)
  }

  // MARK: Search

  @Test func searchMatchesTextIgnoringCaseAndDiacritics() async {
    let (viewModel, _, _) = makeViewModel(entries: [
      HistoryEntryFixtures.entry(1, "Hello!"),
      HistoryEntryFixtures.entry(
        2, "Água, por favor.", language: .brazilianPortuguese),
    ])
    await viewModel.search("AGUA")
    #expect(viewModel.entries.map(\.text) == ["Água, por favor."])
    #expect(viewModel.isSearching)
    await viewModel.search("hello")
    #expect(viewModel.entries.map(\.text) == ["Hello!"])
    await viewModel.clearSearch()
    #expect(!viewModel.isSearching)
    #expect(viewModel.entries.count == 2)
  }

  @Test func searchWithoutMatchesShowsNoResultsNotEmpty() async {
    let (viewModel, _, _) = makeViewModel(entries: [HistoryEntryFixtures.entry(1, "Hello!")])
    await viewModel.search("zzzz no match")
    #expect(viewModel.entries.isEmpty)
    #expect(viewModel.showsNoResultsState)
    #expect(!viewModel.showsEmptyState)
  }

  // MARK: Disabled mode

  @Test func disabledHistoryWithEntriesShowsBannerAndKeepsEntriesVisible() async {
    let entry = HistoryEntryFixtures.entry(1, "Recorded before the switch")
    let (viewModel, _, _) = makeViewModel(entries: [entry], isHistoryEnabled: false)
    await viewModel.load()
    #expect(!viewModel.isHistoryEnabled)
    #expect(viewModel.entries == [entry])
    #expect(viewModel.showsDisabledBanner)
    #expect(!viewModel.showsDisabledState)
    #expect(!viewModel.showsEmptyState)
  }

  @Test func disabledHistoryWithoutEntriesShowsDisabledState() async {
    let (viewModel, _, _) = makeViewModel(isHistoryEnabled: false)
    await viewModel.load()
    #expect(viewModel.showsDisabledState)
    #expect(!viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
  }

  @Test func disabledHistoryStillDeletesEntries() async {
    let entry = HistoryEntryFixtures.entry(1, "Recorded before the switch")
    let (viewModel, history, _) = makeViewModel(
      entries: [entry], isHistoryEnabled: false)
    await viewModel.load()
    viewModel.requestDelete(entry)
    #expect(await viewModel.confirmPendingDeletion())
    #expect(await history.storedEntries().isEmpty)
    #expect(viewModel.showsDisabledState)
  }

  // MARK: Delete

  @Test func requestingDeleteOnlyMarksConfirmationUntilCancelled() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, history, _) = makeViewModel(entries: [entry])
    await viewModel.load()
    viewModel.requestDelete(entry)
    #expect(viewModel.entryPendingDeletion == entry)
    viewModel.cancelDelete()
    #expect(viewModel.entryPendingDeletion == nil)
    #expect(await history.storedEntries() == [entry])
  }

  @Test func confirmedDeleteRemovesEntryAndReloads() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, history, _) = makeViewModel(entries: [entry])
    await viewModel.load()
    viewModel.requestDelete(entry)
    #expect(await viewModel.confirmPendingDeletion())
    #expect(viewModel.entryPendingDeletion == nil)
    #expect(viewModel.entries.isEmpty)
    #expect(await history.storedEntries().isEmpty)
    #expect(viewModel.showsEmptyState)
  }

  @Test func deletingMissingEntryReportsNotFoundAndKeepsList() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _) = makeViewModel(entries: [entry])
    await viewModel.load()
    let deleted = await viewModel.deleteEntry(id: HistoryEntryFixtures.missingID)
    #expect(!deleted)
    #expect(viewModel.error == .notFound(id: HistoryEntryFixtures.missingID))
    #expect(viewModel.entries == [entry])
  }

  // MARK: Clear all

  @Test func clearAllRequiresConfirmationAndRemovesEveryEntry() async {
    let (viewModel, history, _) = makeViewModel(entries: [
      HistoryEntryFixtures.entry(1, "one"), HistoryEntryFixtures.entry(2, "two"),
    ])
    await viewModel.load()
    viewModel.requestClearAll()
    #expect(viewModel.isConfirmingClearAll)
    #expect(await viewModel.clearAll())
    #expect(!viewModel.isConfirmingClearAll)
    #expect(viewModel.entries.isEmpty)
    #expect(await history.storedEntries().isEmpty)
  }

  @Test func cancellingClearAllWritesNothing() async {
    let (viewModel, history, _) = makeViewModel(entries: [
      HistoryEntryFixtures.entry(1, "one")
    ])
    await viewModel.load()
    viewModel.requestClearAll()
    viewModel.cancelClearAll()
    #expect(!viewModel.isConfirmingClearAll)
    #expect(await history.storedEntries().count == 1)
  }

  @Test func clearAllFailureReportsErrorAndKeepsEntries() async {
    let entry = HistoryEntryFixtures.entry(1, "one")
    let (viewModel, history, _) = makeViewModel(entries: [entry])
    await viewModel.load()
    await history.injectError(.storageFailure, for: .historyClear)
    viewModel.requestClearAll()
    #expect(!(await viewModel.clearAll()))
    #expect(viewModel.error == .storageFailure)
    #expect(viewModel.entries == [entry])
    #expect(await history.storedEntries() == [entry])
  }

  // MARK: Save as phrase

  @Test func saveAsPhraseAddsEntryToBankAndKeepsHistory() async {
    let entry = HistoryEntryFixtures.entry(
      1, "Água, por favor.", language: .brazilianPortuguese, source: .phraseBank)
    let (viewModel, history, phrases, _) = makeActionViewModel(entries: [entry])
    await viewModel.load()

    let saved = await viewModel.saveAsPhrase(entry)

    #expect(saved != nil)
    #expect(viewModel.savedPhrase == saved)
    #expect(viewModel.savedEntryID == entry.id)
    #expect(viewModel.error == nil)
    let bank = await phrases.storedPhrases()
    #expect(bank.count == 1)
    #expect(bank.first?.text == entry.text)
    #expect(bank.first?.language == entry.language)
    #expect(bank.first?.source == .savedFromUtterance)
    #expect(await history.storedEntries() == [entry])
  }

  @Test func saveAsPhraseFailureReportsErrorAndShowsNoFeedback() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, phrases, _) = makeActionViewModel(entries: [entry])
    await viewModel.load()
    await phrases.injectError(.storageFailure, for: .phraseAdd)

    let saved = await viewModel.saveAsPhrase(entry)

    #expect(saved == nil)
    #expect(viewModel.error == .storageFailure)
    #expect(viewModel.savedPhrase == nil)
    #expect(viewModel.savedEntryID == nil)
  }

  @Test func saveAsPhraseWithoutPhraseRepositoryDoesNothing() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _) = makeViewModel(entries: [entry])
    await viewModel.load()

    let saved = await viewModel.saveAsPhrase(entry)

    #expect(saved == nil)
    #expect(viewModel.savedPhrase == nil)
    #expect(viewModel.error == nil)
  }

  @Test func savedFeedbackIsDismissedAndClearedWithTheEntry() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _, _) = makeActionViewModel(entries: [entry])
    await viewModel.load()
    #expect(await viewModel.saveAsPhrase(entry) != nil)

    viewModel.dismissSavedFeedback()
    #expect(viewModel.savedPhrase == nil)

    #expect(await viewModel.saveAsPhrase(entry) != nil)
    viewModel.requestDelete(entry)
    #expect(await viewModel.confirmPendingDeletion())
    #expect(viewModel.savedPhrase == nil)
  }

  // MARK: Speak again

  @Test func speakRowUsesEntryTextAndLanguage() async {
    let entry = HistoryEntryFixtures.entry(
      1, "Olá!", language: .brazilianPortuguese, source: .phraseBank)
    let (viewModel, _, _, tts) = makeActionViewModel(entries: [entry])
    await viewModel.load()

    let spoke = await viewModel.speak(entry)

    #expect(spoke)
    #expect(viewModel.speakingEntryID == nil)
    #expect(viewModel.ttsError == nil)
    #expect(
      await tts.events
        == [.speak(TTSUtterance(text: entry.text, language: entry.language))])
  }

  @Test func speakFailureReportsTTSErrorAndClearsSpeaking() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _, tts) = makeActionViewModel(entries: [entry])
    await viewModel.load()
    await tts.enqueueSpeakFailure(.voiceUnavailable)

    let spoke = await viewModel.speak(entry)

    #expect(!spoke)
    #expect(viewModel.speakingEntryID == nil)
    #expect(viewModel.ttsError == .voiceUnavailable)
    viewModel.clearTTSError()
    #expect(viewModel.ttsError == nil)
  }

  @Test func speakInvalidEntryTextFailsWithoutCallingService() async {
    let entry = HistoryEntryFixtures.entry(1, "   ")
    let (viewModel, _, _, tts) = makeActionViewModel(entries: [entry])
    await viewModel.load()

    let spoke = await viewModel.speak(entry)

    #expect(!spoke)
    #expect(viewModel.ttsError == .emptyText)
    #expect(await tts.events.isEmpty)
  }

  @Test func speakWithoutServiceDoesNothing() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _) = makeViewModel(entries: [entry])
    await viewModel.load()

    #expect(!(await viewModel.speak(entry)))
    #expect(viewModel.speakingEntryID == nil)
    #expect(viewModel.ttsError == nil)
  }

  @Test func stopSpeakingCancelsPlaybackAndClearsState() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _, tts) = makeActionViewModel(entries: [entry])
    await viewModel.load()
    await tts.enqueueSpeakResponse(.delayed(.seconds(60)))

    let playback = Task { await viewModel.speak(entry) }
    await tts.waitUntilSpeaking()
    #expect(viewModel.speakingEntryID == entry.id)

    await viewModel.stopSpeaking()
    #expect(viewModel.speakingEntryID == nil)
    #expect(await playback.value)
    #expect(viewModel.speakingEntryID == nil)
  }

  @Test func deletingSpeakingEntryStopsPlayback() async {
    let entry = HistoryEntryFixtures.entry(1, "Hello!")
    let (viewModel, _, _, tts) = makeActionViewModel(entries: [entry])
    await viewModel.load()
    await tts.enqueueSpeakResponse(.delayed(.seconds(60)))

    let playback = Task { await viewModel.speak(entry) }
    await tts.waitUntilSpeaking()
    #expect(await viewModel.deleteEntry(id: entry.id))
    #expect(viewModel.speakingEntryID == nil)
    #expect(await playback.value)
  }

  @Test func disabledHistoryStillSpeaksAndSavesEntries() async {
    let entry = HistoryEntryFixtures.entry(1, "Recorded before the switch")
    let (viewModel, _, phrases, tts) = makeActionViewModel(
      entries: [entry], isHistoryEnabled: false)
    await viewModel.load()
    #expect(viewModel.showsDisabledBanner)
    #expect(viewModel.canSpeak)
    #expect(viewModel.canSavePhrase)

    #expect(await viewModel.speak(entry))
    #expect(await viewModel.saveAsPhrase(entry) != nil)
    #expect(await tts.events.count == 1)
    #expect(await phrases.storedPhrases().count == 1)
  }

  // MARK: Load failures and races

  @Test func failedLoadDoesNotMarkLoadedOrShowEmptyState() async {
    let repository = ScriptedHistoryRepository(errorsByQuery: ["fail": .storageFailure])
    let viewModel = HistoryViewModel(
      historyRepository: repository, settingsRepository: FakeSettingsRepository())
    await viewModel.search("fail")
    #expect(viewModel.error == .storageFailure)
    #expect(!viewModel.hasLoaded)
    #expect(!viewModel.showsEmptyState)
    #expect(!viewModel.showsNoResultsState)
    #expect(!viewModel.isLoading)
  }

  @Test func olderSlowerLoadCannotOverwriteNewerResults() async {
    let older = HistoryEntryFixtures.entry(1, "older")
    let newer = HistoryEntryFixtures.entry(2, "newer")
    let repository = ScriptedHistoryRepository(
      entriesByQuery: ["older": [older], "newer": [newer]], heldQuery: "older")
    let viewModel = HistoryViewModel(
      historyRepository: repository, settingsRepository: FakeSettingsRepository())

    viewModel.searchText = "older"
    let olderLoad = Task { await viewModel.load() }
    await repository.waitUntilHeldLoadStarts()

    viewModel.searchText = "newer"
    await viewModel.load()
    #expect(viewModel.entries == [newer])

    // The older load finishes last; its result must be dropped.
    await repository.releaseHeldLoadResult()
    await olderLoad.value
    #expect(viewModel.entries == [newer])
    #expect(!viewModel.isLoading)
  }

  // MARK: Row content and view construction

  @Test func rowContentCarriesVerbatimTextLabelsAndStableIdentifiers() throws {
    let entry = HistoryEntryFixtures.entry(1, "  Hello!  ", source: .speech)
    let strings = HistoryStrings(localeIdentifier: "en")
    let content = HistoryRowContent(
      entry: entry,
      strings: strings,
      locale: Locale(identifier: "en_US"),
      timeZone: try #require(TimeZone(secondsFromGMT: 0)),
      calendar: Calendar(identifier: .gregorian)
    )
    #expect(content.id == entry.id)
    #expect(content.text == "  Hello!  ")
    #expect(content.sourceLabel == strings.sourceLabel(for: .speech))
    #expect(!content.timestampText.isEmpty)
    #expect(content.metadataText.contains(content.sourceLabel))
    #expect(content.metadataText.contains(content.timestampText))
    #expect(content.speakLabel == strings.speakAction)
    #expect(content.speakHint == strings.speakHint)
    #expect(content.speakingLabel == strings.speakingLabel)
    #expect(content.savePhraseLabel == strings.savePhraseAction)
    #expect(content.savePhraseHint == strings.savePhraseHint)
    #expect(content.deleteLabel == strings.deleteAction)
    #expect(content.deleteHint == strings.deleteHint)
    #expect(content.rowIdentifier == HistoryAccessibilityID.row(entry: entry))
    #expect(content.speakIdentifier == HistoryAccessibilityID.speak(entry: entry))
    #expect(content.savePhraseIdentifier == HistoryAccessibilityID.savePhrase(entry: entry))
    #expect(content.speakingIdentifier == HistoryAccessibilityID.speaking(entry: entry))
    #expect(content.deleteIdentifier == HistoryAccessibilityID.delete(entry: entry))
  }

  @Test func everySourceHasALocalizedLabel() {
    for locale in ["en", "pt-BR"] {
      let strings = HistoryStrings(localeIdentifier: locale)
      let labels = UtteranceSource.allCases.map { strings.sourceLabel(for: $0) }
      #expect(Set(labels).count == UtteranceSource.allCases.count)
      for label in labels {
        #expect(!label.isEmpty)
      }
    }
  }

  @Test func historyViewsBuild() {
    let settings = FakeSettingsRepository()
    let history = FakeHistoryRepository(settings: settings)
    _ = HistoryView(historyRepository: history, settingsRepository: settings)
    _ = HistoryView(
      historyRepository: history,
      settingsRepository: settings,
      ttsService: FakeTTSService(),
      phraseRepository: FakePhraseRepository()
    )
    _ = HistoryView(
      viewModel: HistoryViewModel(
        historyRepository: history, settingsRepository: settings),
      strings: HistoryStrings(localeIdentifier: "pt-BR"),
      screenIdentifier: ShellAccessibilityID.screen(.history)
    )
    _ = HistoryRowView(entry: HistoryEntryFixtures.entry(1, "Hello!")) {}
    _ = HistorySettingsSection(
      settingsRepository: settings, historyRepository: history)
  }
}
