import Observation
import VocalisContracts
import VocalisConversation
import VocalisFeatures

/// What lives as long as the app, above the places and windows: the Talk
/// store, first run, and the one speech output.
///
/// One per process, because the speech input has a single event consumer and a
/// conversation must survive a change of place.
@MainActor
@Observable
final class AppSession {
  let environment: AppEnvironment
  /// Speech output for every place. With a speech input it holds the
  /// microphone while it plays, so the app never hears itself.
  let ttsService: (any TTSService)?
  /// ``ttsService`` with the voice and rate saved in Settings, for Talk and
  /// Urgent. Settings itself previews through the plain one.
  let savedVoiceTTSService: (any TTSService)?
  /// Holds the screen on while Talk listens.
  let screenAwake = ScreenAwakeController.system
  /// `nil` in an environment without the services Talk needs.
  let talkStore: TalkStore?
  /// `nil` without a settings repository.
  let firstRun: FirstRunViewModel?

  init(environment: AppEnvironment) {
    self.environment = environment

    let tts: (any TTSService)?
    if let base = environment.ttsService, let input = environment.speechInput {
      tts = HalfDuplexTTSService(base: base, input: input)
    } else {
      tts = environment.ttsService
    }
    ttsService = tts
    let speaker = Self.withSavedVoice(tts, voices: environment.ttsVoiceCatalog)
    savedVoiceTTSService = speaker

    var store: TalkStore?
    if let expansion = environment.expansionService, let tts = speaker {
      let settings = environment.settingsRepository
      let rephraser = ExpansionTalkRephraser(
        service: expansion, judge: environment.faithfulnessJudge,
        guardrails: environment.guardrailPolicy, style: { await Self.style(from: settings) })
      store = TalkStore(
        language: UrgentBoardViewModel.language(),
        availableModes: Self.availableModes(for: environment),
        dependencies: TalkDependencies(
          rephraser: rephraser,
          tts: tts,
          speechInput: environment.speechInput,
          reader: environment.conversationReader,
          summarizer: environment.conversationReader,
          saving: environment.candidateSaving,
          conversations: environment.conversationRepository,
          settings: settings))
    }
    store?.onKeepScreenAwakeChange = { [screenAwake] in screenAwake.keepAwake($0) }
    store?.message.pasteStandIn = environment.pastedMessageStandIn
    talkStore = store

    let talk = store
    firstRun = environment.settingsRepository.map { repository in
      FirstRunViewModel(
        settingsRepository: repository,
        modelProvider: environment.conversationReader as? any OnDeviceModelAvailabilityProviding,
        onAnswer: { talk?.send(.settingsChanged($0)) })
    }
  }

  private static func withSavedVoice(
    _ tts: (any TTSService)?, voices: (any TTSVoiceCatalog)?
  ) -> (any TTSService)? {
    guard let tts, let voices else { return tts }
    return SavedVoiceTTSService(
      base: tts, preferences: UserDefaultsTTSVoicePreferencesStore(), voices: voices)
  }

  /// Quick and Live speak without a tap, so they are offered only when both
  /// checks can run on this device: the rules and the faithfulness judge. A
  /// Release build never offers them until the judge has been measured (D32).
  static func availableModes(
    for environment: AppEnvironment, offersAutoSpeak: Bool = buildOffersAutoSpeak
  ) -> Set<ConversationMode> {
    guard offersAutoSpeak, environment.guardrailPolicy != nil,
      environment.faithfulnessJudge?.isAvailable == true
    else { return [.choose] }
    return [.choose, .quick, .live]
  }

  static var buildOffersAutoSpeak: Bool {
    #if DEBUG
      true
    #else
      false
    #endif
  }

  /// The user's own style and instructions, for new wordings.
  private nonisolated static func style(from repository: (any SettingsRepository)?) async
    -> ExpansionStyle?
  {
    guard let basics = try? await repository?.personalizationBasics() else { return nil }
    let instructions = basics.instructions.trimmingCharacters(in: .whitespacesAndNewlines)
    guard basics.style != nil || !instructions.isEmpty else { return nil }
    return ExpansionStyle(name: basics.style?.rawValue ?? "custom", summary: instructions)
  }
}
