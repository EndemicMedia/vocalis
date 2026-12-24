/// How the composition root wires services for one launch.
public enum AppRunMode: String, Sendable, CaseIterable {
  /// Production wiring. Concrete services come from the VocalisKit service
  /// targets; until a service lands, its slot holds a placeholder.
  case live

  /// Test wiring. Only deterministic fakes from `VocalisTestSupport`: no real
  /// models, no network, no microphone. Selected by ``LaunchOptions``.
  case test

  /// Whether a service from `origin` may be wired in this run mode.
  ///
  /// Test mode accepts fakes only. Live mode accepts both, because services
  /// that have not landed yet are wired as placeholders.
  public func allows(_ origin: ServiceOrigin) -> Bool {
    switch self {
    case .live:
      return true
    case .test:
      return origin == .fake
    }
  }
}

/// Injection seam between the `Vocalis` app target and the view tree.
///
/// The app target is the single composition root: it builds one
/// `AppEnvironment` at launch from ``LaunchOptions`` and passes it to the
/// views. Views reach services only through the protocols stored here, never
/// through concrete types, and never downcast them.
///
/// Each contract freeze ticket (V2 to V8) adds its service protocols to
/// `Services/` and one protocol-typed property per protocol here (V2-T02
/// wired the three V2 repositories). Passing a repository to the initializer
/// also appends it to ``services``, so the run-mode audit always covers it;
/// do not pass the same instance in both places.
///
/// Shell UI state (``ShellViewModel``, ``StatusPresenter``) is not stored
/// here. It is the same in both run modes, so UI tests exercise the real
/// shell; only services are swapped for fakes.
public struct AppEnvironment: Sendable {
  /// Run mode chosen at launch.
  public let runMode: AppRunMode

  /// Every service wired into this environment, in wiring order: the
  /// services passed explicitly first, then any wired services in property
  /// order (phrase, history, settings, TTS, voice catalog, history recording,
  /// LLM, expansion, guardrail, candidate saving, profile, context preset,
  /// vocabulary, feedback, urgent phrase, onboarding, model manager,
  /// conversation, speech input, conversation reader, faithfulness judge).
  ///
  /// The composition root and tests audit this list against ``runMode``; see
  /// ``disallowedServices``.
  public let services: [any AppService]

  /// Phrase bank storage (V2-T01 contract, wired in V2-T02), or `nil` when
  /// this environment wires no phrase repository (the ``test`` fallback,
  /// previews, and package-test helpers that wire no repositories).
  public let phraseRepository: (any PhraseRepository)?

  /// Utterance history storage (V2-T01 contract, wired in V2-T02), or `nil`
  /// when unwired. Views must handle `nil` as "no history wired", never
  /// force-unwrap.
  public let historyRepository: (any HistoryRepository)?

  /// Settings and profile-basics storage (V2-T01 contract, wired in V2-T02),
  /// or `nil` when unwired. In a wired environment this is the same store
  /// the ``historyRepository`` reads its history switch from.
  public let settingsRepository: (any SettingsRepository)?

  /// Speech output (V3-T01 contract, wired in V3-T13), or `nil` when
  /// unwired. In test mode this is the deterministic fake.
  public let ttsService: (any TTSService)?

  /// Installed system voices (V3-T01 contract, wired in V3-T13), or `nil`.
  public let ttsVoiceCatalog: (any TTSVoiceCatalog)?

  /// History recorder for spoken utterances (V3-T01 contract, wired in
  /// V3-T13), or `nil`.
  public let historyRecording: (any HistoryRecording)?

  /// Local LLM runtime (V4-T01 contract), or `nil`. In test mode this is the
  /// deterministic fake; the adapter in `VocalisAI` is the only place that
  /// imports MLX or Core ML.
  public let llmService: (any LLMService)?

  /// Fragment-to-candidates orchestration (V4-T01 contract), or `nil`.
  public let expansionService: (any ExpansionService)?

  /// Candidate validation policy (V4-T01 contract), or `nil`.
  public let guardrailPolicy: (any GuardrailPolicy)?

  /// Candidate save wiring for history and the phrase bank (V4-T01
  /// contract), or `nil`.
  public let candidateSaving: (any CandidateSaving)?

  /// Styles, preferences and personalization reset (V5-T01 contract), or `nil`.
  public let profileRepository: (any ProfileRepository)?

  /// Context presets (V5-T01 contract), or `nil`.
  public let contextPresetRepository: (any ContextPresetRepository)?

  /// Custom vocabulary (V5-T01 contract), or `nil`.
  public let vocabularyRepository: (any VocabularyRepository)?

  /// Explicit feedback and learned preferences (V5-T01 contract), or `nil`.
  public let feedbackStore: (any PersonalizationFeedbackStore)?

  /// Curated urgent phrases (V5-T01 contract), or `nil`.
  public let urgentPhraseProvider: (any UrgentPhraseProvider)?

  /// Onboarding progress (V5-T01 contract), or `nil`.
  public let onboardingStateStore: (any OnboardingStateStore)?

  /// Local model management and offline readiness (V7-T01 contract), or
  /// `nil`.
  public let modelManager: (any ModelManager)?

  /// Conversation records of the history store, or `nil` when unwired. The
  /// same instance as ``historyRepository`` in a wired environment.
  public let conversationRepository: (any ConversationRepository)?

  /// Microphone and on-device recognition, or `nil` when nothing can hear. In
  /// test mode this is the scripted fake.
  public let speechInput: (any SpeechInput)?

  /// Readings and summaries of what others say, or `nil`.
  public let conversationReader: (any ConversationReader & PartnerSummarizing)?

  /// The second look at a rewrite for Quick and Live, or `nil` when there is
  /// none; those modes are then not offered.
  public let faithfulnessJudge: (any FaithfulnessJudging)?

  /// Message mode only: the text a UI test pastes. Stands in for the system
  /// Paste button, which a test cannot press. `nil` in the live app.
  public let pastedMessageStandIn: String?

  /// Creates an environment for `runMode` that wires `services` plus any
  /// repositories passed here.
  ///
  /// The initializer does not reject services; call
  /// ``wiresOnlyAllowedServices`` to audit the result.
  public init(
    runMode: AppRunMode,
    services: [any AppService] = [],
    phraseRepository: (any PhraseRepository)? = nil,
    historyRepository: (any HistoryRepository)? = nil,
    settingsRepository: (any SettingsRepository)? = nil,
    ttsService: (any TTSService)? = nil,
    ttsVoiceCatalog: (any TTSVoiceCatalog)? = nil,
    historyRecording: (any HistoryRecording)? = nil,
    llmService: (any LLMService)? = nil,
    expansionService: (any ExpansionService)? = nil,
    guardrailPolicy: (any GuardrailPolicy)? = nil,
    candidateSaving: (any CandidateSaving)? = nil,
    profileRepository: (any ProfileRepository)? = nil,
    contextPresetRepository: (any ContextPresetRepository)? = nil,
    vocabularyRepository: (any VocabularyRepository)? = nil,
    feedbackStore: (any PersonalizationFeedbackStore)? = nil,
    urgentPhraseProvider: (any UrgentPhraseProvider)? = nil,
    onboardingStateStore: (any OnboardingStateStore)? = nil,
    modelManager: (any ModelManager)? = nil,
    conversationRepository: (any ConversationRepository)? = nil,
    speechInput: (any SpeechInput)? = nil,
    conversationReader: (any ConversationReader & PartnerSummarizing)? = nil,
    faithfulnessJudge: (any FaithfulnessJudging)? = nil,
    pastedMessageStandIn: String? = nil
  ) {
    self.runMode = runMode
    var wired = services
    if let phraseRepository {
      wired.append(phraseRepository)
    }
    if let historyRepository {
      wired.append(historyRepository)
    }
    if let settingsRepository {
      wired.append(settingsRepository)
    }
    if let ttsService {
      wired.append(ttsService)
    }
    if let ttsVoiceCatalog {
      wired.append(ttsVoiceCatalog)
    }
    if let historyRecording {
      wired.append(historyRecording)
    }
    if let llmService {
      wired.append(llmService)
    }
    if let expansionService {
      wired.append(expansionService)
    }
    if let guardrailPolicy {
      wired.append(guardrailPolicy)
    }
    if let candidateSaving {
      wired.append(candidateSaving)
    }
    if let profileRepository {
      wired.append(profileRepository)
    }
    if let contextPresetRepository {
      wired.append(contextPresetRepository)
    }
    if let vocabularyRepository {
      wired.append(vocabularyRepository)
    }
    if let feedbackStore {
      wired.append(feedbackStore)
    }
    if let urgentPhraseProvider {
      wired.append(urgentPhraseProvider)
    }
    if let onboardingStateStore {
      wired.append(onboardingStateStore)
    }
    if let modelManager {
      wired.append(modelManager)
    }
    if let conversationRepository {
      wired.append(conversationRepository)
    }
    if let speechInput {
      wired.append(speechInput)
    }
    if let conversationReader {
      wired.append(conversationReader)
    }
    if let faithfulnessJudge {
      wired.append(faithfulnessJudge)
    }
    self.services = wired
    self.phraseRepository = phraseRepository
    self.historyRepository = historyRepository
    self.settingsRepository = settingsRepository
    self.ttsService = ttsService
    self.ttsVoiceCatalog = ttsVoiceCatalog
    self.historyRecording = historyRecording
    self.llmService = llmService
    self.expansionService = expansionService
    self.guardrailPolicy = guardrailPolicy
    self.candidateSaving = candidateSaving
    self.profileRepository = profileRepository
    self.contextPresetRepository = contextPresetRepository
    self.vocabularyRepository = vocabularyRepository
    self.feedbackStore = feedbackStore
    self.urgentPhraseProvider = urgentPhraseProvider
    self.onboardingStateStore = onboardingStateStore
    self.modelManager = modelManager
    self.conversationRepository = conversationRepository
    self.speechInput = speechInput
    self.conversationReader = conversationReader
    self.faithfulnessJudge = faithfulnessJudge
    self.pastedMessageStandIn = pastedMessageStandIn
  }

  /// `true` when every service is a fake and the app must not touch real
  /// models, the network, or the microphone.
  public var isTestMode: Bool {
    runMode == .test
  }

  /// Services whose ``AppService/origin`` ``runMode`` does not allow, in
  /// wiring order. Empty for a valid environment.
  public var disallowedServices: [any AppService] {
    services.filter { !runMode.allows($0.origin) }
  }

  /// `true` when ``runMode`` allows every wired service: in test mode, every
  /// service is a fake.
  public var wiresOnlyAllowedServices: Bool {
    disallowedServices.isEmpty
  }
}

extension AppEnvironment {
  /// Environment with fakes only.
  ///
  /// The safe default for previews and for any view tree that was not given an
  /// environment explicitly: forgetting to inject one never reaches a real
  /// service. It wires no services and no repositories, so it also serves
  /// as the fail-closed fallback when a composed environment fails its
  /// audit.
  public static let test = AppEnvironment(runMode: .test)
}
