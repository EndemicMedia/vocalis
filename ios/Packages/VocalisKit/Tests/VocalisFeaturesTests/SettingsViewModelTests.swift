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

  @Test func noticeThenAnswerFinishes() async throws {
    let repository = fresh()
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    #expect(model.phase == .step(.notice))
    await model.acceptNotice()
    #expect(model.phase == .step(.answeringStyle))
    await model.choose(.iSayIt)
    #expect(model.phase == .done)
    #expect(try await repository.conversationSettings().answeringStyle == .iSayIt)
    #expect(try await repository.firstRunProgress() == .finished)
  }

  @Test func resumesAtTheQuestion() async {
    let repository = FakeSettingsRepository(
      firstRun: FirstRunProgress(noticeAccepted: true))
    let model = FirstRunViewModel(settingsRepository: repository)
    await model.load()
    #expect(model.phase == .step(.answeringStyle))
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
