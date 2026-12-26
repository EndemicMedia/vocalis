import Foundation
import Observation
import VocalisContracts

/// One line of "What was said". Lines live in memory only.
public struct TalkLine: Identifiable, Hashable, Sendable {
  public enum Speaker: String, Sendable {
    case them
    case spokenByVocalis
    case you
    /// Heard close and loud; a guess the user can correct.
    case probablyYou
  }

  public let id: Int
  public internal(set) var speaker: Speaker
  public let text: String
  /// Caught by the microphone, so who said it can be corrected.
  public var isHeard = false
}

/// What the status says about listening.
public enum TalkHearing: String, Sendable {
  case notListening, listening, listeningToYou, speaking, paused, live
}

/// Everything the store talks to. Only the first two are required.
public struct TalkDependencies: Sendable {
  public var rephraser: any TalkRephrasing
  /// With a ``speechInput``, pass a ``HalfDuplexTTSService`` so the app never
  /// hears itself.
  public var tts: any TTSService
  /// `nil`: nothing can hear, and the screen offers no voice control.
  public var speechInput: (any SpeechInput)?
  /// Readings of what the others say. `nil` shows none.
  public var reader: (any ConversationReader)?
  public var summarizer: (any PartnerSummarizing)?
  public var saving: (any CandidateSaving)?
  public var conversations: (any ConversationRepository)?
  /// Where the user's choices and language are kept.
  public var settings: (any SettingsRepository)?
  public var now: @Sendable () -> Date
  public var sleep: @Sendable (TimeInterval) async throws -> Void

  public init(
    rephraser: any TalkRephrasing,
    tts: any TTSService,
    speechInput: (any SpeechInput)? = nil,
    reader: (any ConversationReader)? = nil,
    summarizer: (any PartnerSummarizing)? = nil,
    saving: (any CandidateSaving)? = nil,
    conversations: (any ConversationRepository)? = nil,
    settings: (any SettingsRepository)? = nil,
    now: @escaping @Sendable () -> Date = { Date() },
    sleep: @escaping @Sendable (TimeInterval) async throws -> Void = {
      try await Task.sleep(for: .seconds($0))
    }
  ) {
    self.rephraser = rephraser
    self.tts = tts
    self.speechInput = speechInput
    self.reader = reader
    self.summarizer = summarizer
    self.saving = saving
    self.conversations = conversations
    self.settings = settings
    self.now = now
    self.sleep = sleep
  }
}

/// The Talk screen's state: ``ConversationSession`` decides, this class runs
/// its effects against the services. Create one per window and keep it alive,
/// so a conversation survives a change of place.
@MainActor
@Observable
public final class TalkStore {
  /// After this long away, other people's words are cleared (`18` section 7.3;
  /// the time is a proposal).
  public static let clearAfterAway: TimeInterval = 5 * 60

  public private(set) var session: ConversationSession
  public private(set) var lines: [TalkLine] = []
  /// The last reading of the others' words, or `nil` while there is none.
  public private(set) var reading: ConversationReading?
  /// The line that led to the tone, for "Why?". In memory only.
  public private(set) var readingReason: String?
  public private(set) var level = 0.0
  private var isSomeoneSpeaking = false
  /// How each offered sentence may sound to the others, by its text.
  public private(set) var impressions: [String: ReplyImpression] = [:]
  private var tipPolicy = TipPolicy()
  /// The line count when a tip was dismissed: it stays away until more is said.
  private var tipDismissedAtLine: Int?
  public private(set) var isMicrophoneOn = false
  /// "Your words so far", while an answer is being captured.
  public private(set) var partialWords = ""
  /// Why the microphone could not be used, until dismissed.
  public private(set) var speechProblem: SpeechReadiness?
  /// The words of a request the user cancelled; they stay retryable.
  public private(set) var cancelledWords: String?
  public private(set) var settingsError: RepositoryError?
  /// Whether the typing field is open. Kept here so it survives a change of place.
  public var isTyping = false
  /// The app's wordings of the current turn, best first.
  public private(set) var rewrites: [TalkRewrite] = []
  public private(set) var compositionError: ExpansionError?
  public private(set) var speechError: TTSError?
  public private(set) var saveError: RepositoryError?
  public private(set) var historyError: RepositoryError?
  public private(set) var didSavePhrase = false
  public private(set) var copiedID: String?
  public private(set) var isRecognitionWeak = false
  public private(set) var isRewording = false
  /// The last thing Vocalis was asked to say, for replay.
  public private(set) var lastSpoken: String?
  /// What the user typed.
  public var draft = ""

  /// Called when the user changes a choice, so the app can keep it.
  public var onSettingsChange: (@MainActor (ConversationSettings) -> Void)?

  /// Called when ``keepsScreenAwake`` changes, so the app can hold the screen on.
  public var onKeepScreenAwakeChange: (@MainActor (Bool) -> Void)?

  public private(set) var language: LanguageTag
  public let canHear: Bool
  /// Message mode: a message pasted from a chat app.
  public let message: MessageStore

  @ObservationIgnored private let services: TalkDependencies
  @ObservationIgnored private var tasks: [Int: Task<Void, Never>] = [:]
  @ObservationIgnored private var nextTask = 0
  @ObservationIgnored private var workTask: Task<Void, Never>?
  @ObservationIgnored private var cancelTask: Task<Void, Never>?
  @ObservationIgnored private var countdownTask: Task<Void, Never>?
  @ObservationIgnored private var stopTask: Task<Void, Never>?
  /// Commands to the speech input, run one after the other.
  @ObservationIgnored private var inputTask: Task<Void, Never>?
  @ObservationIgnored private var readingTask: Task<Void, Never>?
  @ObservationIgnored private var settingsTask: Task<Void, Never>?
  @ObservationIgnored private var listenTask: Task<Void, Never>?
  @ObservationIgnored private var recordTask: Task<Void, Never>?
  @ObservationIgnored private var speechGeneration = 0
  @ObservationIgnored private var isListeningRequested = false
  @ObservationIgnored private var wasCapturing = false
  /// The speech input's turn that carries the user's answer.
  @ObservationIgnored private var answerInputTurn: Int?
  /// The session turn waiting for the transcript of the answer.
  @ObservationIgnored private var awaitingAnswer: TurnID?
  @ObservationIgnored private var isClosedByInput = false
  @ObservationIgnored private var retryAnswerAfterAccess = false
  @ObservationIgnored private var leftAt: Date?
  private var nextLine = 0
  @ObservationIgnored private var voice = SpeakingDetector()
  /// Levels of each heard turn, until its words arrive.
  @ObservationIgnored private var turnLevels: [Int: [Double]] = [:]
  @ObservationIgnored private var openHeardTurn: Int?
  @ObservationIgnored private var sampleLevels: [Double] = []
  public private(set) var voiceLevelSample = VoiceLevelSample.idle
  @ObservationIgnored private var ownWords = ""
  @ObservationIgnored private var turnSource = UtteranceSource.text
  @ObservationIgnored private var nextSource: UtteranceSource?
  @ObservationIgnored private var conversation: Conversation?
  @ObservationIgnored private var isConversationSaved = false
  @ObservationIgnored private var wasKeepingScreenAwake = false
  @ObservationIgnored private var isTalkShown = false

  public init(
    language: LanguageTag = .english,
    settings: ConversationSettings = ConversationSettings(),
    availableModes: Set<ConversationMode> = [.choose],
    dependencies: TalkDependencies
  ) {
    self.language = language
    self.services = dependencies
    self.canHear = dependencies.speechInput != nil
    self.message = MessageStore(
      language: language, rephraser: dependencies.rephraser, reader: dependencies.reader,
      tts: dependencies.tts)
    self.session = ConversationSession(
      language: language, settings: settings, availableModes: availableModes)
    message.honor(settings)
  }

  // MARK: Derived

  public var settings: ConversationSettings { session.settings }
  /// Whether the user said yes to reading the conversation.
  public var showsReadings: Bool { settings.showsReadings }

  /// "Show less" and "Show more". Kept with the other choices.
  public func setShowsReadings(_ isShown: Bool) {
    var changed = settings
    changed.readingLevel = isShown ? .standard : .simple
    apply(changed)
  }

  /// Layout of Talk only; the conversation is the same in every view.
  public var view: TalkView {
    get { settings.talkView }
    set {
      var changed = settings
      changed.talkView = newValue
      apply(changed)
    }
  }
  public var moment: AnswerMoment { session.moment }
  public var phase: ConversationPhase { session.phase }

  public var isConversationRunning: Bool {
    phase == .listening || phase == .paused || phase == .askingEnd
  }

  /// The screen must stay on while the conversation is listening: a locked
  /// screen would stop it. Paused, ended and backgrounded all release it.
  /// Face to face stays on also while paused: the other person is reading it.
  public var keepsScreenAwake: Bool {
    phase == .listening || (view == .faceToFace && isTalkShown && isConversationRunning)
  }

  /// Whether a turn of the user's voice is waiting for its words.
  public var isWaitingForTranscript: Bool { awaitingAnswer != nil }

  public var hearing: TalkHearing {
    if session.isVocalisSpeaking { return .speaking }
    // The microphone is on, so it is said, also between conversations.
    if voiceLevelSample == .listening { return .listeningToYou }
    // The user's own turn, also inside a running conversation (`20` section 6.2).
    if session.answer == .capturing { return .listeningToYou }
    switch session.microphone {
    case .conversation: return session.mode == .live ? .live : .listening
    case .answerOnly: return .listeningToYou
    case .heldForSpeech: return .speaking
    case .off: return phase == .paused ? .paused : .notListening
    }
  }

  /// "Speaking now" from the sound level: `nil` while nothing is being heard,
  /// which includes all the time Vocalis speaks.
  public var speakingNow: Bool? {
    switch session.microphone {
    case .conversation, .answerOnly: isSomeoneSpeaking
    case .off, .heldForSpeech: nil
    }
  }

  /// The one line of help for this moment, if any.
  public func tip(isSimple: Bool) -> TipKind? {
    guard phase == .listening, tipDismissedAtLine != nextLine else { return nil }
    return tipPolicy.tip(
      for: TipSituation(
        moment: moment, isSimple: isSimple, isWriting: isTyping,
        tone: settings.shows(.tone) ? reading?.tone : nil,
        questionsInARow: questionsInARow))
  }

  public func markTipNotHelpful(_ kind: TipKind) {
    tipPolicy.markNotHelpful(kind)
    tipDismissedAtLine = nextLine
  }

  private var questionsInARow: Int {
    guard !session.questions.isEmpty else { return 0 }
    return lines.reversed().prefix { $0.speaker == .them && $0.text.hasSuffix("?") }.count
  }

  /// "That was me" and "That was them", for a line the microphone caught. The
  /// correction stays in memory: nothing is added to History.
  public func correctSpeaker(of id: Int, isMe: Bool) {
    guard let index = lines.firstIndex(where: { $0.id == id && $0.isHeard }),
      isMe ? lines[index].speaker != .you : lines[index].speaker != .them
    else { return }
    // A guess never reached the session, so it gets the whole line now.
    let wasGuess = lines[index].speaker == .probablyYou
    lines[index].speaker = isMe ? .you : .them
    let text = lines[index].text
    if isMe {
      send(.thatWasMe(text))
    } else if wasGuess {
      send(.partnerLine(text, isQuestion: text.hasSuffix("?")))
    } else if text.hasSuffix("?") {
      send(.partnerAsked(text))
    }
    clearReading()
    if lines.contains(where: { $0.speaker == .them }) { read() }
  }

  /// The words of the current turn, as typed or heard.
  public var currentOwnWords: String? {
    switch session.answer {
    case .transcribing, .capturing, .idle, .nothingHeard: nil
    case .choosing(let wordings), .judging(let wordings), .countdown(let wordings, _):
      wordings.ownWords
    default: ownWords.isEmpty ? nil : ownWords
    }
  }

  public var canSubmit: Bool {
    !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && moment != .composing
  }

  public var canSpeakDraft: Bool {
    !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  // MARK: Intents

  /// Starts to read the speech input. Safe to call on every appearance.
  public func activate() {
    isTalkShown = true
    announceScreenAwakeChange()
    guard listenTask == nil, let input = services.speechInput else { return }
    listenTask = Task { [weak self] in
      for await event in input.events {
        guard let self else { return }
        self.receive(event)
      }
    }
  }

  /// Reads the stored choices and language. Safe to call on every appearance.
  public func load() async {
    guard let repository = services.settings else { return }
    await settingsTask?.value
    if let stored = try? await repository.conversationSettings() {
      send(.settingsChanged(stored))
    }
    if let profile = try? await repository.profileBasics() {
      setLanguage(profile.primaryLanguage)
    }
  }

  /// Changes the language between conversations; ignored during one.
  private func setLanguage(_ new: LanguageTag) {
    guard new != language, phase == .none || phase == .ended, session.answer == .idle else {
      return
    }
    let isAssisted = session.isAssistiveTechnologyRunning
    language = new
    message.language = new
    session = ConversationSession(
      language: new, settings: session.settings, availableModes: session.availableModes)
    _ = session.handle(.assistiveTechnology(isRunning: isAssisted))
  }

  /// "Continue" on the explanation: asks the system for access and carries on
  /// with what the user wanted.
  public func allowSpeech() {
    guard let input = services.speechInput else { return }
    let language = language
    track(
      Task { [weak self] in
        let readiness = await input.requestAccess(for: language)
        guard let self else { return }
        guard readiness == .ready else {
          self.speechProblem = readiness
          return
        }
        self.speechProblem = nil
        // An answer the user asked for stays an answer: it never resumes
        // listening to everyone.
        if self.retryAnswerAfterAccess {
          self.retryAnswerAfterAccess = false
          self.send(.answerByVoice)
        } else if self.phase == .paused {
          self.send(.resume)
        }
      })
  }

  public func dismissSpeechProblem() {
    speechProblem = nil
    retryAnswerAfterAccess = false
  }

  public func start() {
    let id = UUID()
    send(.start(conversationID: id))
    guard phase == .listening else { return }
    lines = []
    clearReading()
    cancelledWords = nil
    conversation = Conversation(id: id, startedAt: services.now())
    isConversationSaved = false
  }

  public func confirmEnd() {
    send(.confirmEnd)
    guard phase == .ended else { return }
    conversation?.endedAt = services.now()
    saveConversation()
    lines = []
    clearReading()
    cancelledWords = nil
    message.close()
  }

  /// "Show other ways" on the typed text.
  public func showOtherWays() {
    guard canSubmit else { return }
    let text = draft
    turnSource = .text
    ownWords = text
    send(.showOtherWays(text))
  }

  /// Asks again for wordings of the same words.
  public func retry() {
    guard !ownWords.isEmpty else { return }
    send(.showOtherWays(ownWords))
  }

  public func speakDraft() {
    guard canSpeakDraft else { return }
    turnSource = .text
    ownWords = draft
    send(.speakAsTyped(draft))
  }

  /// A wording of this turn: `nil` is the user's own words.
  public func speakWording(_ index: Int?) {
    send(.speak(rewrite: index))
  }

  public func showLarge(_ index: Int?) {
    send(.showLarge(rewrite: index))
  }

  /// A fixed sentence: a ready-made answer, "I need a moment" or a phrase.
  public func quickReply(_ text: String, kind: QuickReplyKind) {
    nextSource = .phraseBank
    send(.quickReply(text, kind))
    if case .showingLarge = session.answer {} else { nextSource = nil }
  }

  /// Speaks a sentence again after it was said.
  public func sayAgain(_ text: String) {
    send(.speakAsTyped(text))
  }

  public func iSaidIt() {
    guard case .showingLarge(let text, _) = session.answer else { return }
    send(.iSaidIt)
    appendLine(.you, text)
    record(text, speaker: .ownVoice)
  }

  // MARK: Leaving

  /// Turns the microphone off, whatever is using it. Nothing turns it on again
  /// by itself.
  public func pauseMicrophone() {
    cancelVoiceLevelSample()
    send(.leftForeground)
  }

  public func enteredBackground() {
    pauseMicrophone()
    leftAt = services.now()
  }

  public func becameActive() {
    guard let left = leftAt else { return }
    leftAt = nil
    if services.now().timeIntervalSince(left) >= Self.clearAfterAway {
      send(.awayTooLong)
      message.close()
    }
  }

  /// The Talk screen is no longer on show. A sentence waiting for its countdown
  /// must not be spoken from somewhere else.
  public func leftTalkScreen() {
    cancelVoiceLevelSample()
    isTalkShown = false
    announceScreenAwakeChange()
    if case .countdown = session.answer { send(.touched) }
  }

  public func markCopied(_ id: String) {
    send(.touched)
    copiedID = id
  }

  public func apply(_ settings: ConversationSettings) {
    send(.settingsChanged(settings))
    persist(settings)
    onSettingsChange?(settings)
  }

  public func setAssistiveTechnology(isRunning: Bool) {
    send(.assistiveTechnology(isRunning: isRunning))
  }

  /// Edit of an app wording: it becomes the user's own.
  ///
  /// - Returns: `false` when the text is empty or too long.
  @discardableResult
  public func edit(_ index: Int, to text: String) -> Bool {
    guard rewrites.indices.contains(index) else { return false }
    let edited = rewrites[index].candidate.edited(to: text)
    do { try edited.validate() } catch { return false }
    rewrites[index] = TalkRewrite(candidate: edited)
    copiedID = nil
    send(.replaceWording(rewrite: index, text: edited.text))
    return true
  }

  /// Text of a wording as shown, including edits.
  public func wordingText(_ index: Int) -> String? {
    rewrites.indices.contains(index) ? rewrites[index].candidate.text : nil
  }

  /// Speaks the wording as shown, edited or not.
  public func speakShown(_ index: Int) {
    guard rewrites.indices.contains(index) else { return }
    speakWording(index)
  }

  /// "Change how it sounds": replaces the first wording of the app.
  public func reword(_ kind: TalkRewording) {
    guard moment == .pick, !isRewording, let first = rewrites.first else { return }
    send(.touched)
    isRewording = true
    let turn = session.turn
    let rephraser = services.rephraser
    let language = language
    track(
      Task { [weak self] in
        do throws(ExpansionError) {
          let result = try await rephraser.reword(
            first.candidate.text, as: kind, language: language)
          guard let self else { return }
          self.isRewording = false
          // Not over an edit the user made while this was on its way.
          guard self.session.turn == turn, let replacement = result.first,
            self.rewrites.first?.candidate == first.candidate
          else { return }
          self.rewrites[0] = replacement
          self.copiedID = nil
          self.send(.replaceWording(rewrite: 0, text: replacement.candidate.text))
        } catch {
          self?.isRewording = false
        }
      })
  }

  public func saveAsPhrase(_ index: Int) {
    guard let saving = services.saving, rewrites.indices.contains(index) else { return }
    let selection = selection(rewrites[index].candidate, speaker: .appVoice)
    track(
      Task { [weak self] in
        do throws(RepositoryError) {
          _ = try await saving.saveAsPhrase(selection)
          self?.didSavePhrase = true
          self?.saveError = nil
        } catch {
          self?.saveError = error
        }
      })
  }

  public func dismissMessages() {
    didSavePhrase = false
    saveError = nil
    historyError = nil
    settingsError = nil
  }

  /// Sends one event to the session and runs what it asks for.
  public func send(_ event: SessionEvent) {
    cancelVoiceLevelSample()
    let turnBefore = session.turn
    let offeredBefore = offeredSentences
    let wasComposing: Bool
    switch session.answer {
    case .composing, .judging: wasComposing = true
    default: wasComposing = false
    }
    // A phrase that was only shown leaves no mark on the next record.
    if case .closeLarge = event { nextSource = nil }
    let effects = session.handle(event)
    switch event {
    case .deviceLocked, .awayTooLong:
      // A guess may be wrong, so "probably you" goes with the others' words.
      lines.removeAll { $0.speaker == .them || $0.speaker == .probablyYou }
      clearReading()
      message.forgetTheirMessage()
    default: break
    }
    if session.turn != turnBefore {
      rewrites = []
      impressions = [:]
      compositionError = nil
      copiedID = nil
      didSavePhrase = false
      saveError = nil
    }
    for effect in effects { run(effect) }
    announceScreenAwakeChange()
    if case .cancel = event, wasComposing, !ownWords.isEmpty {
      cancelledWords = ownWords
    } else if session.turn != turnBefore || session.answer != .idle {
      cancelledWords = nil
    }
    syncInput()
    if case .settingsChanged = event { honorReadingChoice() }
    if offeredSentences != offeredBefore { noteImpressions() }
  }

  /// Forgets what the user no longer wants read, and reads what they now do.
  private func honorReadingChoice() {
    message.honor(settings)
    if !settings.showsReadings {
      clearReading()
    } else if reading == nil, isConversationRunning, lines.contains(where: { $0.speaker == .them })
    {
      read()
    }
    if settings.shows(.impression) { noteImpressions() } else { impressions = [:] }
  }

  private var offeredSentences: [String] {
    guard case .choosing(let wordings) = session.answer else { return [] }
    return [wordings.ownWords] + wordings.rewrites
  }

  /// "How this may land", after the sentences are on screen: nothing waits for it.
  private func noteImpressions() {
    let missing = offeredSentences.filter { impressions[$0] == nil }
    guard settings.shows(.impression), let reader = services.reader, !missing.isEmpty else {
      return
    }
    let others = lines.filter { $0.speaker == .them }.map(\.text)
    let language = language
    let turn = session.turn
    track(
      Task { [weak self] in
        for sentence in missing {
          let impression = await reader.impression(of: sentence, after: others, language: language)
          guard let self, self.session.turn == turn, self.settings.shows(.impression) else {
            return
          }
          self.impressions[sentence] = impression
        }
      })
  }

  private func announceScreenAwakeChange() {
    guard keepsScreenAwake != wasKeepingScreenAwake else { return }
    wasKeepingScreenAwake = keepsScreenAwake
    onKeepScreenAwakeChange?(keepsScreenAwake)
  }

  /// Waits until the started work is done. For tests.
  public func settle() async {
    while let (key, task) = tasks.first {
      await task.value
      tasks[key] = nil
    }
  }

  // MARK: Input

  private func receive(_ event: SpeechInputEvent) {
    if voiceLevelSample == .listening {
      receiveForSample(event)
      return
    }
    switch event {
    case .microphone(let isOn):
      isMicrophoneOn = isOn
      if !isOn {
        level = 0
        // The open turn is dropped and reports nothing more.
        if let openHeardTurn { turnLevels[openHeardTurn] = nil }
        openHeardTurn = nil
      }
    case .level(let value):
      level = value
      hear(level: value)
      if let openHeardTurn { turnLevels[openHeardTurn, default: []].append(value) }
    case .started(let turn):
      if turn.kind == .heard { openHeardTurn = turn.id }
      guard turn.kind == .answer else { break }
      answerInputTurn = turn.id
      partialWords = ""
    case .partial(let turn, let words):
      if turn.id == answerInputTurn { partialWords = words }
    case .softEndpoint:
      break
    case .closed(let turn, _):
      if turn.id == openHeardTurn { openHeardTurn = nil }
      guard turn.id == answerInputTurn, session.answer == .capturing else { break }
      isClosedByInput = true
      send(.turnClosed)
    case .transcript(let turn, let result):
      switch turn.kind {
      case .heard:
        heard(result.transcript, levels: turnLevels.removeValue(forKey: turn.id) ?? [])
      case .answer:
        guard turn.id == answerInputTurn else { break }
        answered(result.transcript, .recognised(result.confidence))
      }
    case .failed(let turn, let error):
      turnLevels[turn.id] = nil
      // Another person's line that could not be recognised is simply absent.
      guard turn.kind == .answer else { break }
      if awaitingAnswer != nil {
        guard turn.id == answerInputTurn else { break }
        answered("", .recognised(nil))
      } else if session.answer == .capturing {
        send(.cancel)
        if error != .cancelled && error != .noSpeech { speechProblem = .recognizerUnavailable }
      }
    case .interrupted:
      isListeningRequested = false
      send(.pause)
    }
  }

  private func hear(level: Double) {
    guard speakingNow != nil else { return }
    let isSpeaking = voice.isSpeaking(level: level, at: services.now())
    if isSpeaking != isSomeoneSpeaking { isSomeoneSpeaking = isSpeaking }
  }

  private func heard(_ text: String, levels: [Double]) {
    let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard session.microphone == .conversation, !line.isEmpty else { return }
    if OwnVoice.isProbablyUser(levels: levels, threshold: settings.ownVoiceLevel) {
      // Not sent on as the others' words, unless the user says it was them.
      appendLine(.probablyYou, line, isHeard: true)
      return
    }
    appendLine(.them, line, isHeard: true)
    send(.partnerLine(line, isQuestion: line.hasSuffix("?")))
    read()
  }

  private func answered(_ text: String, _ recognition: RecognitionTrust) {
    guard let turn = awaitingAnswer else { return }
    awaitingAnswer = nil
    answerInputTurn = nil
    partialWords = ""
    guard session.turn == turn else { return }
    turnSource = .speech
    ownWords = text
    if case .recognised(let confidence?) = recognition {
      isRecognitionWeak = confidence.value < 0.5
    } else {
      isRecognitionWeak = false
    }
    send(.transcript(turn: turn, text: text, recognition: recognition))
  }

  /// Tone and style of the others' words. Slow and optional: nothing waits for it.
  private func read() {
    guard settings.showsReadings, let reader = services.reader else { return }
    readingTask?.cancel()
    let others = lines.filter { $0.speaker == .them }.map(\.text)
    let id = conversation?.id
    let language = language
    readingTask = track(
      Task { [weak self] in
        let result = await reader.read(lines: others, language: language)
        guard !Task.isCancelled, let self, self.isConversationRunning,
          self.conversation?.id == id
        else { return }
        // Unclear in every respect means nothing could be read: show nothing.
        guard result.hasEnoughWords, result != .unclear else {
          self.clearReading()
          return
        }
        self.reading = result
        self.readingReason = result.toneLineIndex.flatMap {
          others.indices.contains($0) ? others[$0] : nil
        }
        if let asked = result.askedIndex, asked == others.count - 1, others.indices.contains(asked)
        {
          self.send(.partnerAsked(others[asked]))
        }
      })
  }

  private func clearReading() {
    readingTask?.cancel()
    reading = nil
    readingReason = nil
  }

  // MARK: Own voice level

  /// Records one sentence of the user to set the "probably you" threshold.
  /// Only between conversations; the words are thrown away.
  public func startVoiceLevelSample() {
    guard let input = services.speechInput, !isConversationRunning, session.answer == .idle,
      voiceLevelSample != .listening
    else { return }
    activate()
    sampleLevels = []
    voiceLevelSample = .listening
    let language = language
    queueInput { [weak self] in
      let readiness = await input.requestAccess(for: language)
      guard self?.voiceLevelSample == .listening else { return }
      do throws(SpeechInputError) {
        guard readiness == .ready else { throw .notReady(readiness) }
        try await input.startAnswer(language: language, profile: .standard)
      } catch {
        self?.voiceLevelSample = .failed
        self?.speechProblem = Self.problem(error)
      }
    }
  }

  public func finishVoiceLevelSample() {
    guard voiceLevelSample == .listening else { return }
    let threshold = OwnVoice.threshold(fromSample: sampleLevels)
    endVoiceLevelSample(as: threshold == nil ? .failed : .idle)
    if let threshold {
      var changed = settings
      changed.ownVoiceLevel = threshold
      apply(changed)
    }
  }

  /// Without a level, every heard line is the other person's again.
  public func forgetVoiceLevel() {
    var changed = settings
    changed.ownVoiceLevel = nil
    apply(changed)
  }

  public func cancelVoiceLevelSample() {
    if voiceLevelSample == .listening { endVoiceLevelSample(as: .idle) }
  }

  private func endVoiceLevelSample(as result: VoiceLevelSample) {
    voiceLevelSample = result
    level = 0
    guard let input = services.speechInput else { return }
    queueInput { await input.discard() }
  }

  private func receiveForSample(_ event: SpeechInputEvent) {
    switch event {
    case .microphone(let isOn): isMicrophoneOn = isOn
    case .level(let value):
      level = value
      sampleLevels.append(value)
    case .closed: finishVoiceLevelSample()
    case .failed, .interrupted: endVoiceLevelSample(as: .failed)
    case .started, .partial, .softEndpoint, .transcript: break
    }
  }

  // MARK: Effects

  private func run(_ effect: SessionEffect) {
    switch effect {
    case .transcribe(let turn):
      awaitingAnswer = turn
      guard let input = services.speechInput else {
        track(Task { [weak self] in self?.answered("", .recognised(nil)) })
        break
      }
      if !isClosedByInput { queueInput { await input.done() } }
    case .cancelWork:
      workTask?.cancel()
      let isAnswering = wasCapturing || awaitingAnswer != nil
      awaitingAnswer = nil
      answerInputTurn = nil
      partialWords = ""
      let rephraser = services.rephraser
      cancelTask = track(Task { await rephraser.cancel() })
      if isAnswering, let input = services.speechInput {
        queueInput { await input.discard() }
      }
    case .compose(let turn, let words):
      ownWords = words
      compositionError = nil
      let rephraser = services.rephraser
      let language = language
      let cancelling = cancelTask
      workTask = track(
        Task { [weak self] in
          await cancelling?.value
          var result: [TalkRewrite] = []
          var failure: ExpansionError?
          do throws(ExpansionError) {
            result = try await rephraser.rephrase(words, language: language)
          } catch {
            failure = error
          }
          guard let self, self.session.turn == turn, self.moment == .composing else { return }
          self.rewrites = result
          self.compositionError = failure == .cancelled ? nil : failure
          self.send(
            .wordings(
              turn: turn, rewrites: result.map(\.candidate.text),
              ruleIssues: result.first?.ruleIssues ?? []))
        })
    case .judge(let turn, let request):
      let rephraser = services.rephraser
      workTask = track(
        Task { [weak self] in
          let verdict = await rephraser.judge(request)
          self?.send(.verdict(turn: turn, verdict))
        })
    case .startCountdown(let turn, let seconds):
      countdownTask?.cancel()
      let sleep = services.sleep
      countdownTask = track(
        Task { [weak self] in
          do { try await sleep(seconds) } catch { return }
          guard !Task.isCancelled else { return }
          self?.send(.countdownElapsed(turn: turn))
        })
    case .cancelCountdown:
      countdownTask?.cancel()
    case .speak(let text, _):
      speak(text)
    case .stopSpeaking:
      speechGeneration += 1
      let tts = services.tts
      stopTask = track(Task { await tts.stop() })
    case .summarize(let request):
      let summarizer = services.summarizer
      let language = language
      track(
        Task { [weak self] in
          let text = await summarizer?.summarize(
            newLines: request.lines, previous: request.previous, language: language)
          self?.send(.summaryReady(text, generation: request.generation))
        })
    case .saveSummary(let record):
      guard conversation?.id == record.conversationID else { break }
      conversation?.summary = ConversationSummary(topic: record.summary)
      saveConversation()
    }
  }

  private func speak(_ text: String) {
    speechGeneration += 1
    let generation = speechGeneration
    speechError = nil
    lastSpoken = text
    appendLine(.spokenByVocalis, text)
    record(text, speaker: .appVoice)
    let tts = services.tts
    let stopping = stopTask
    let utterance = TTSUtterance(text: text, language: language)
    track(
      Task { [weak self] in
        await stopping?.value
        // The microphone must be in step before the voice starts.
        await self?.inputTask?.value
        guard let self, self.speechGeneration == generation else { return }
        do throws(TTSError) {
          try await tts.speak(utterance)
        } catch {
          if self.speechGeneration == generation { self.speechError = error }
        }
        if self.speechGeneration == generation { self.send(.speechFinished) }
      })
  }

  private func selection(_ candidate: Candidate, speaker: UtteranceSpeaker) -> CandidateSelection {
    let isOwn = candidate.isUserAuthored && !candidate.isEdited
    let source = nextSource ?? turnSource
    return CandidateSelection(
      candidate: candidate,
      inputText: isOwn || ownWords.isEmpty ? candidate.text : ownWords,
      language: language,
      inputSource: source,
      spokenAt: services.now(),
      conversationID: isConversationRunning ? conversation?.id : nil,
      speaker: speaker,
      heardText: source == .speech && !ownWords.isEmpty ? ownWords : nil)
  }

  private func record(_ text: String, speaker: UtteranceSpeaker) {
    let written = nextSource == nil ? rewrites.first { $0.candidate.text == text } : nil
    let candidate = written?.candidate ?? Candidate(text: text, isUserAuthored: true)
    let selection = selection(candidate, speaker: speaker)
    nextSource = nil
    guard let saving = services.saving, settings.isHistoryEnabled else { return }
    if !isConversationSaved { saveConversation() }
    let previous = recordTask
    recordTask = track(
      Task { [weak self] in
        await previous?.value
        do throws(RepositoryError) {
          _ = try await saving.recordInHistory(selection)
        } catch {
          self?.historyError = error
        }
      })
  }

  /// Nothing is saved before something was said or heard, so a conversation
  /// whose listening never started leaves no empty entry.
  private func saveConversation() {
    guard let repository = services.conversations, let conversation,
      settings.isHistoryEnabled, session.hasContent
    else { return }
    isConversationSaved = true
    let previous = recordTask
    recordTask = track(
      Task { [weak self] in
        await previous?.value
        do throws(RepositoryError) {
          _ = try await repository.saveConversation(conversation)
        } catch {
          self?.historyError = error
        }
      })
  }

  private func appendLine(_ speaker: TalkLine.Speaker, _ text: String, isHeard: Bool = false) {
    guard isConversationRunning else { return }
    nextLine += 1
    lines.append(TalkLine(id: nextLine, speaker: speaker, text: text, isHeard: isHeard))
  }

  /// "Clear what was said".
  public func clearWhatWasSaid() {
    send(.clearWhatWasSaid)
    lines = []
    clearReading()
  }

  private func persist(_ settings: ConversationSettings) {
    guard let repository = services.settings else { return }
    let previous = settingsTask
    settingsTask = track(
      Task { [weak self] in
        await previous?.value
        do throws(RepositoryError) {
          try await repository.setConversationSettings(settings)
          self?.settingsError = nil
        } catch {
          self?.settingsError = error
        }
      })
  }

  /// Brings the speech input in line with what the session needs.
  private func syncInput() {
    guard let input = services.speechInput else { return }
    let use = session.microphone
    let isCapturing = session.answer == .capturing
    let startsAnswer = isCapturing && !wasCapturing
    wasCapturing = isCapturing
    if use == .off { level = 0 }
    if speakingNow == nil {
      voice = SpeakingDetector()
      isSomeoneSpeaking = false
    }
    let language = language
    if startsAnswer {
      activate()
      answerInputTurn = nil
      isClosedByInput = false
      partialWords = ""
      speechProblem = nil
      retryAnswerAfterAccess = false
      queueInput { [weak self] in
        do throws(SpeechInputError) {
          try await input.startAnswer(language: language, profile: .standard)
        } catch {
          self?.answerFailed(error)
        }
      }
    }
    switch use {
    case .conversation, .heldForSpeech:
      guard !isListeningRequested else { break }
      isListeningRequested = true
      activate()
      speechProblem = nil
      queueInput { [weak self] in
        do throws(SpeechInputError) {
          try await input.startListening(language: language, profile: .standard)
        } catch {
          self?.listeningFailed(error)
        }
      }
    case .off:
      guard isListeningRequested else { break }
      isListeningRequested = false
      queueInput { await input.pauseListening() }
    case .answerOnly:
      break
    }
  }

  private func listeningFailed(_ error: SpeechInputError) {
    isListeningRequested = false
    speechProblem = Self.problem(error)
    retryAnswerAfterAccess = false
    send(.pause)
  }

  private func answerFailed(_ error: SpeechInputError) {
    if session.answer == .capturing { send(.cancel) }
    speechProblem = Self.problem(error)
    retryAnswerAfterAccess = true
  }

  private static func problem(_ error: SpeechInputError) -> SpeechReadiness {
    switch error {
    case .notReady(let readiness): readiness
    case .capture(.permissionDenied): .microphoneDenied
    case .capture: .recognizerUnavailable
    }
  }

  private func queueInput(_ command: @escaping @MainActor () async -> Void) {
    let previous = inputTask
    inputTask = track(
      Task {
        await previous?.value
        await command()
      })
  }

  @discardableResult
  private func track(_ task: Task<Void, Never>) -> Task<Void, Never> {
    nextTask += 1
    let key = nextTask
    tasks[key] = task
    Task { [weak self] in
      await task.value
      self?.tasks[key] = nil
    }
    return task
  }
}
