import Foundation
import Observation
import VocalisContracts

/// One line of "What was said". Lines live in memory only.
public struct TalkLine: Identifiable, Hashable, Sendable {
  public enum Speaker: String, Sendable {
    case them
    case spokenByVocalis
    case you
  }

  public let id: Int
  public let speaker: Speaker
  public let text: String
}

/// What the status says about listening.
public enum TalkHearing: String, Sendable {
  case notListening, listening, listeningToYou, speaking, paused, live
}

/// Everything the store talks to. Only the first two are required.
public struct TalkDependencies: Sendable {
  public var rephraser: any TalkRephrasing
  public var tts: any TTSService
  public var speechInput: any TalkSpeechInput
  public var insight: any TalkInsight
  public var summarizer: (any PartnerSummarizing)?
  public var saving: (any CandidateSaving)?
  public var conversations: (any ConversationRepository)?
  public var now: @Sendable () -> Date
  public var sleep: @Sendable (TimeInterval) async throws -> Void

  public init(
    rephraser: any TalkRephrasing,
    tts: any TTSService,
    speechInput: any TalkSpeechInput = UnavailableSpeechInput(),
    insight: any TalkInsight = PunctuationTalkInsight(),
    summarizer: (any PartnerSummarizing)? = nil,
    saving: (any CandidateSaving)? = nil,
    conversations: (any ConversationRepository)? = nil,
    now: @escaping @Sendable () -> Date = { Date() },
    sleep: @escaping @Sendable (TimeInterval) async throws -> Void = {
      try await Task.sleep(for: .seconds($0))
    }
  ) {
    self.rephraser = rephraser
    self.tts = tts
    self.speechInput = speechInput
    self.insight = insight
    self.summarizer = summarizer
    self.saving = saving
    self.conversations = conversations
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
  public private(set) var session: ConversationSession
  public private(set) var lines: [TalkLine] = []
  public private(set) var readings: [TalkReading] = []
  public private(set) var level = 0.0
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

  public let language: LanguageTag
  public let canHear: Bool

  @ObservationIgnored private let services: TalkDependencies
  @ObservationIgnored private var tasks: [Int: Task<Void, Never>] = [:]
  @ObservationIgnored private var nextTask = 0
  @ObservationIgnored private var workTask: Task<Void, Never>?
  @ObservationIgnored private var cancelTask: Task<Void, Never>?
  @ObservationIgnored private var countdownTask: Task<Void, Never>?
  @ObservationIgnored private var stopTask: Task<Void, Never>?
  @ObservationIgnored private var microphoneTask: Task<Void, Never>?
  @ObservationIgnored private var listenTask: Task<Void, Never>?
  @ObservationIgnored private var recordTask: Task<Void, Never>?
  @ObservationIgnored private var speechGeneration = 0
  @ObservationIgnored private var microphone = MicrophoneUse.off
  @ObservationIgnored private var nextLine = 0
  @ObservationIgnored private var ownWords = ""
  @ObservationIgnored private var turnSource = UtteranceSource.text
  @ObservationIgnored private var nextSource: UtteranceSource?
  @ObservationIgnored private var conversation: Conversation?

  public init(
    language: LanguageTag = .english,
    settings: ConversationSettings = ConversationSettings(),
    availableModes: Set<ConversationMode> = [.choose],
    dependencies: TalkDependencies
  ) {
    self.language = language
    self.services = dependencies
    self.canHear = dependencies.speechInput.isAvailable
    self.session = ConversationSession(
      language: language, settings: settings, availableModes: availableModes)
  }

  // MARK: Derived

  public var settings: ConversationSettings { session.settings }
  public var moment: AnswerMoment { session.moment }
  public var phase: ConversationPhase { session.phase }

  public var isConversationRunning: Bool {
    phase == .listening || phase == .paused || phase == .askingEnd
  }

  public var hearing: TalkHearing {
    if session.isVocalisSpeaking { return .speaking }
    switch session.microphone {
    case .conversation: return session.mode == .live ? .live : .listening
    case .answerOnly: return .listeningToYou
    case .heldForSpeech: return .speaking
    case .off: return phase == .paused ? .paused : .notListening
    }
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
    guard listenTask == nil, canHear else { return }
    let input = services.speechInput
    listenTask = Task { [weak self] in
      for await event in await input.events() {
        guard let self else { return }
        await self.receive(event)
      }
    }
  }

  public func start() {
    let id = UUID()
    send(.start(conversationID: id))
    guard phase == .listening else { return }
    lines = []
    readings = []
    conversation = Conversation(id: id, startedAt: services.now())
    saveConversation()
  }

  public func confirmEnd() {
    send(.confirmEnd)
    guard phase == .ended else { return }
    conversation?.endedAt = services.now()
    saveConversation()
    lines = []
    readings = []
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

  public func markCopied(_ id: String) {
    send(.touched)
    copiedID = id
  }

  public func apply(_ settings: ConversationSettings) {
    send(.settingsChanged(settings))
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
    send(.touched)
    return true
  }

  /// Text of a wording as shown, including edits.
  public func wordingText(_ index: Int) -> String? {
    rewrites.indices.contains(index) ? rewrites[index].candidate.text : nil
  }

  /// Speaks or shows the wording as shown, edited or not.
  public func speakShown(_ index: Int) {
    guard rewrites.indices.contains(index) else { return }
    let candidate = rewrites[index].candidate
    if candidate.isEdited {
      send(.speakAsTyped(candidate.text))
    } else {
      speakWording(index)
    }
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
          guard self.session.turn == turn, let replacement = result.first, !self.rewrites.isEmpty
          else { return }
          self.rewrites[0] = replacement
          self.copiedID = nil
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
  }

  /// Sends one event to the session and runs what it asks for.
  public func send(_ event: SessionEvent) {
    let turnBefore = session.turn
    // A phrase that was only shown leaves no mark on the next record.
    if case .closeLarge = event { nextSource = nil }
    let effects = session.handle(event)
    if session.turn != turnBefore {
      rewrites = []
      compositionError = nil
      copiedID = nil
      didSavePhrase = false
      saveError = nil
    }
    for effect in effects { run(effect) }
    syncMicrophone()
  }

  /// Waits until the started work is done. For tests.
  public func settle() async {
    while let (key, task) = tasks.first {
      await task.value
      tasks[key] = nil
    }
  }

  // MARK: Input

  private func receive(_ event: TalkHeardEvent) async {
    switch event {
    case .level(let value):
      level = value
    case .userSpeechStarted(let speaker):
      send(.userSpeechStarted(speaker))
    case .turnEnded:
      send(.turnClosed)
    case .partnerLine(let text):
      let isQuestion = await services.insight.isQuestion(text, language: language)
      guard session.microphone == .conversation else { return }
      appendLine(.them, text)
      send(.partnerLine(text, isQuestion: isQuestion))
      let others = lines.filter { $0.speaker == .them }.map(\.text)
      let new = await services.insight.readings(lines: others, language: language)
      if isConversationRunning { readings = new }
    }
  }

  // MARK: Effects

  private func run(_ effect: SessionEffect) {
    switch effect {
    case .transcribe(let turn):
      let input = services.speechInput
      workTask = track(
        Task { [weak self] in
          let transcript: TalkTranscript
          do throws(STTError) {
            transcript = try await input.finishTurn()
          } catch {
            transcript = TalkTranscript(text: "")
          }
          guard let self, self.session.turn == turn else { return }
          self.turnSource = .speech
          self.ownWords = transcript.text
          if case .recognised(let confidence?) = transcript.recognition {
            self.isRecognitionWeak = confidence.value < 0.5
          } else {
            self.isRecognitionWeak = false
          }
          self.send(
            .transcript(turn: turn, text: transcript.text, recognition: transcript.recognition))
        })
    case .cancelWork:
      workTask?.cancel()
      let rephraser = services.rephraser
      let input = services.speechInput
      cancelTask = track(
        Task {
          await rephraser.cancel()
          await input.discardTurn()
        })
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

  private func saveConversation() {
    guard let repository = services.conversations, let conversation,
      settings.isHistoryEnabled
    else { return }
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

  private func appendLine(_ speaker: TalkLine.Speaker, _ text: String) {
    guard isConversationRunning else { return }
    nextLine += 1
    lines.append(TalkLine(id: nextLine, speaker: speaker, text: text))
  }

  /// "Clear what was said".
  public func clearWhatWasSaid() {
    send(.clearWhatWasSaid)
    lines = []
    readings = []
  }

  private func syncMicrophone() {
    let use = session.microphone
    guard use != microphone, canHear else { return }
    microphone = use
    if use == .off { level = 0 }
    let input = services.speechInput
    let previous = microphoneTask
    microphoneTask = track(
      Task {
        await previous?.value
        await input.setMicrophone(use)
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
