import Foundation
import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

@MainActor
@Suite("SettingsViewModel")
struct SettingsViewModelTests {
  private func loaded(
    _ repository: FakeSettingsRepository,
    modes: Set<ConversationMode> = [.choose, .quick, .live]
  ) async -> SettingsViewModel {
    let model = SettingsViewModel(settingsRepository: repository, availableModes: modes)
    await model.load()
    return model
  }

  @Test func changesArePersisted() async throws {
    let repository = FakeSettingsRepository()
    let model = await loaded(repository)
    model.setAnsweringStyle(.iSayIt)
    model.setUnsureBehaviour(.showChoicesThenSpeak(after: 99), for: .live)
    model.setDelay(-1, for: .quick)
    model.setStyle(.warm)
    model.setLanguage(.brazilianPortuguese)
    await model.flush()

    let conversation = try await repository.conversationSettings()
    #expect(conversation.answeringStyle == .iSayIt)
    #expect(conversation.liveUnsure == .showChoicesThenSpeak(after: 15))
    #expect(conversation.quickDelay == 0)
    #expect(try await repository.personalizationBasics().style == .warm)
    #expect(try await repository.profileBasics().primaryLanguage == .brazilianPortuguese)
  }

  @Test func automaticModeNeedsConfirmation() async throws {
    let repository = FakeSettingsRepository()
    let model = await loaded(repository)
    model.selectMode(.quick)
    #expect(model.mode == .choose)
    #expect(model.modeAwaitingConfirmation == .quick)
    model.confirmMode()
    await model.flush()
    #expect(model.mode == .quick)
    #expect(try await repository.conversationSettings().confirmedModes == [.quick])
  }

  @Test func unavailableModeIsNotSelected() async {
    let model = await loaded(FakeSettingsRepository(), modes: [.choose])
    model.selectMode(.live)
    #expect(model.modes == [.choose])
    #expect(model.modeAwaitingConfirmation == nil)
  }

  @Test func staleSettingsNeverTurnHistoryOn() async throws {
    let repository = FakeSettingsRepository()
    let model = await loaded(repository)
    try await repository.setHistoryEnabled(false)
    model.setAnsweringStyle(.iSayIt)
    await model.flush()
    #expect(try await repository.conversationSettings().isHistoryEnabled == false)
  }

  @Test func readingsStayOffUntilALevelIsChosen() async throws {
    let repository = FakeSettingsRepository()
    let model = await loaded(repository)
    #expect(!model.conversation.showsReadings)
    model.setReadingLevel(.standard)
    model.setShows(.tone, false)
    model.setVoiceInputGesture(.hold)
    model.setPlaysSounds(false)
    await model.flush()

    let stored = try await repository.conversationSettings()
    #expect(!stored.shows(.tone))
    #expect(stored.shows(.style))
    #expect(stored.voiceInputGesture == .hold)
    #expect(!stored.playsSounds)
    let data = try JSONEncoder().encode(stored)
    #expect(try JSONDecoder().decode(ConversationSettings.self, from: data) == stored)
  }

  @Test func nothingIsWrittenWhenTheReadFailed() async {
    let repository = FakeSettingsRepository()
    await repository.injectError(.storageFailure, for: .settingsRead)
    let model = await loaded(repository)
    model.setAnsweringStyle(.iSayIt)
    await model.flush()
    #expect(model.error == .storageFailure)
    #expect(await repository.writeCount == 0)
  }
}

@MainActor
@Suite("FirstRunViewModel")
struct FirstRunViewModelTests {
  private func fresh() -> FakeSettingsRepository {
    FakeSettingsRepository(firstRun: FirstRunProgress())
  }

  @Test func sixStepsThenFinished() async throws {
    let repository = fresh()
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    #expect(model.phase == .step(.welcome))
    model.start()
    await model.acceptNotice()
    model.selectLanguage(.brazilianPortuguese)
    await model.confirmLanguage()
    await model.choose(.iSayIt)
    #expect(model.phase == .step(.level))
    await model.confirmLevel()
    #expect(model.phase == .step(.level), "nothing is chosen in advance")
    model.selectLevel(.standard)
    await model.confirmLevel()
    await model.finish()
    #expect(model.phase == .done)
    let settings = try await repository.conversationSettings()
    #expect(settings.answeringStyle == .iSayIt)
    #expect(settings.readingLevel == .standard)
    #expect(try await repository.profileBasics().primaryLanguage == .brazilianPortuguese)
    #expect(try await repository.firstRunProgress() == .finished)
  }

  @Test func theChosenLanguageIsAnnouncedOnceStored() async {
    let repository = fresh()
    var announced = 0
    let model = FirstRunViewModel(settingsRepository: repository, onAnswer: { announced += 1 })
    await model.load()
    model.start()
    await model.acceptNotice()
    model.selectLanguage(.brazilianPortuguese)
    await model.confirmLanguage()
    #expect(announced == 1)
  }

  @Test func theExampleWritesNothing() async {
    let repository = fresh()
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    model.start()
    await model.acceptNotice()
    await model.confirmLanguage()
    await model.choose(.vocalisSpeaks)
    model.selectLevel(.simple)
    await model.confirmLevel()
    await model.finish(showingExample: true)
    #expect(model.phase == .example)
    let writes = await repository.writeCount
    model.closeExample()
    #expect(model.phase == .done)
    #expect(await repository.writeCount == writes)
  }

  @Test func resumesAfterTheNotice() async {
    let repository = FakeSettingsRepository(
      firstRun: FirstRunProgress(noticeAccepted: true))
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    #expect(model.phase == .step(.language))
  }

  @Test func skipLeavesTheStyleUnasked() async throws {
    let repository = fresh()
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    await model.skip()
    #expect(model.phase == .done)
    #expect(try await repository.conversationSettings().answeringStyle == nil)
    #expect(try await repository.firstRunProgress().isCompleted)
  }

  @Test func unreadableProgressDoesNotBlockTheApp() async {
    let repository = fresh()
    await repository.injectError(.storageFailure, for: .settingsRead)
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    #expect(model.phase == .done)
  }
}
