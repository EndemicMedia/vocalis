import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

/// View-model tests of the history section in settings against the V2-T01
/// fake repositories (V2-T09, FR-066).
@Suite("HistorySettingsViewModel")
@MainActor
struct HistorySettingsViewModelTests {
  private func makeViewModel(
    entries: [HistoryEntry] = [],
    isHistoryEnabled: Bool = true
  ) -> (HistorySettingsViewModel, FakeSettingsRepository, FakeHistoryRepository) {
    let profile = LocalDataFixtures.defaultSettings.profile
    let settings = FakeSettingsRepository(
      settings: AppSettings(isHistoryEnabled: isHistoryEnabled, profile: profile))
    let history = FakeHistoryRepository(settings: settings, entries: entries)
    return (
      HistorySettingsViewModel(settingsRepository: settings, historyRepository: history),
      settings,
      history
    )
  }

  @Test func loadReadsToggleAndStoredEntryState() async {
    let (viewModel, _, _) = makeViewModel(
      entries: [HistoryEntryFixtures.entry(1, "Hello!")], isHistoryEnabled: false)
    await viewModel.load()
    #expect(viewModel.hasLoaded)
    #expect(!viewModel.isHistoryEnabled)
    #expect(viewModel.hasStoredEntries)
    #expect(viewModel.error == nil)
  }

  @Test func togglingOffWritesThroughSettingsRepository() async {
    let (viewModel, settings, _) = makeViewModel()
    await viewModel.load()
    #expect(await viewModel.setHistoryEnabled(false))
    #expect(!viewModel.isHistoryEnabled)
    let stored = try? await settings.settings()
    #expect(stored?.isHistoryEnabled == false)
    #expect(await settings.writeCount == 1)
  }

  @Test func unchangedToggleWritesNothing() async {
    let (viewModel, settings, _) = makeViewModel()
    await viewModel.load()
    #expect(await viewModel.setHistoryEnabled(true))
    #expect(await settings.writeCount == 0)
  }

  @Test func offersDeletingStoredHistoryOnlyWhenEntriesExist() async {
    let (withEntries, _, _) = makeViewModel(entries: [HistoryEntryFixtures.entry(1, "Hello!")])
    await withEntries.load()
    #expect(withEntries.offersDeleteStoredHistory)
    _ = await withEntries.setHistoryEnabled(false)
    #expect(withEntries.offersDeleteStoredHistory)

    let (withoutEntries, _, _) = makeViewModel()
    await withoutEntries.load()
    #expect(!withoutEntries.offersDeleteStoredHistory)
    _ = await withoutEntries.setHistoryEnabled(false)
    #expect(!withoutEntries.offersDeleteStoredHistory)
  }

  @Test func deleteExistingHistoryClearsStoredEntries() async {
    let (viewModel, _, history) = makeViewModel(entries: [
      HistoryEntryFixtures.entry(1, "one"), HistoryEntryFixtures.entry(2, "two"),
    ])
    await viewModel.load()
    _ = await viewModel.setHistoryEnabled(false)
    viewModel.requestDeleteExisting()
    #expect(viewModel.isConfirmingDeleteExisting)
    #expect(await viewModel.deleteExistingHistory())
    #expect(!viewModel.isConfirmingDeleteExisting)
    #expect(!viewModel.hasStoredEntries)
    #expect(await history.storedEntries().isEmpty)
  }

  @Test func cancellingDeleteExistingWritesNothing() async {
    let (viewModel, _, history) = makeViewModel(entries: [HistoryEntryFixtures.entry(1, "Hello!")])
    await viewModel.load()
    _ = await viewModel.setHistoryEnabled(false)
    viewModel.requestDeleteExisting()
    viewModel.cancelDeleteExisting()
    #expect(!viewModel.isConfirmingDeleteExisting)
    #expect(await history.storedEntries().count == 1)
  }

  @Test func togglePersistsAcrossRelaunch() async {
    let (first, settings, history) = makeViewModel()
    await first.load()
    _ = await first.setHistoryEnabled(false)

    // A new screen over the same store sees the persisted switch.
    let relaunched = HistorySettingsViewModel(
      settingsRepository: settings, historyRepository: history)
    await relaunched.load()
    #expect(!relaunched.isHistoryEnabled)
  }

  @Test func failedToggleReportsErrorAndKeepsValue() async {
    let settings = FailingSettingsRepository()
    let history = FakeHistoryRepository(settings: settings)
    let viewModel = HistorySettingsViewModel(
      settingsRepository: settings, historyRepository: history)
    await viewModel.load()
    #expect(!(await viewModel.setHistoryEnabled(false)))
    #expect(viewModel.error == .storageFailure)
    #expect(viewModel.isHistoryEnabled)
    #expect(!viewModel.isSaving)
  }

  @Test func failedLoadReportsErrorWithoutMarkingLoaded() async {
    let repository = ScriptedHistoryRepository(errorsByQuery: ["": .storageFailure])
    let viewModel = HistorySettingsViewModel(
      settingsRepository: FakeSettingsRepository(), historyRepository: repository)
    await viewModel.load()
    #expect(viewModel.error == .storageFailure)
    #expect(!viewModel.hasLoaded)
    #expect(!viewModel.isLoading)
  }
}
