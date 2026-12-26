import Foundation
import VocalisContracts

/// The conversation around the answer (`20` section 6.2.3).
public enum ConversationPhase: String, Hashable, Sendable, CaseIterable {
  case none
  case setup
  case listening
  case paused
  /// "End this conversation?" Listening goes on until the answer.
  case askingEnd
  case ended
  case message
}

/// What "Your answer" shows. `21` section 4 names five moments (listen, they
/// ask, hearing, pick, speaking); `20` section 6.2.6 adds the other three.
public enum AnswerMoment: String, Hashable, Sendable, CaseIterable {
  case listen
  case theyAsk
  case hearing
  case composing
  case pick
  case speaking
  case after
  case nothingHeard
}

public typealias TurnID = Int

/// Who the microphone is on for, if at all.
public enum MicrophoneUse: String, Hashable, Sendable {
  case off
  case conversation
  /// "Answer by voice" with nothing else listening: this answer only.
  case answerOnly
  /// Half-duplex: frames are dropped while Vocalis speaks.
  case heldForSpeech
}

/// The wordings of one turn. The own words come first.
public struct Wordings: Hashable, Sendable {
  public var ownWords: String
  public var rewrites: [String]
  public var ruleIssues: Set<RewriteRuleIssue>
  public var recognition: RecognitionTrust
  public var speaker: SpeakerCheck
  /// Why nothing was spoken by itself; empty in Choose.
  public var doubts: Set<AutoSpeakBlock> = []
}

public struct Countdown: Hashable, Sendable {
  public var speech: TimedSpeech
}

public enum AnswerPhase: Hashable, Sendable {
  case idle
  case capturing
  case transcribing
  case composing
  /// Quick and Live: waiting for the judge.
  case judging(Wordings)
  case choosing(Wordings)
  case countdown(Wordings, Countdown)
  case showingLarge(String, Wordings?)
  case speaking(String)
  case said(String)
  case nothingHeard
}

/// Fixed one-tap sentences and phrases. None needs a model.
public enum QuickReplyKind: String, Hashable, Sendable {
  /// Answers the open question.
  case answer
  /// "I need a moment", "Can you say that another way?", a phrase: the
  /// question stays open.
  case aside
}

public struct AskedQuestion: Hashable, Sendable {
  public var id: Int
  public var text: String
}

public enum SessionEvent: Hashable, Sendable {
  // Conversation
  case openSetup
  case start(conversationID: UUID)
  case pause
  case resume
  case askEnd
  case goBack
  case confirmEnd
  case finish
  case openMessage
  case closeMessage
  case clearWhatWasSaid
  case leftForeground
  case deviceLocked
  case awayTooLong
  // Other people
  case partnerLine(String, isQuestion: Bool)
  /// The reading found that an earlier line, not marked then, asked something.
  case partnerAsked(String)
  case notForMe
  /// A heard line was the user's own, so it asks them nothing.
  case thatWasMe(String)
  case summaryReady(String?, generation: Int)
  // The user's turn
  case answerByVoice
  /// Live only: listening heard the user start.
  case userSpeechStarted(SpeakerCheck)
  case turnClosed
  case cancel
  case transcript(turn: TurnID, text: String, recognition: RecognitionTrust)
  case showOtherWays(String)
  case speakAsTyped(String)
  /// The user tapped Speak on a sentence: aloud, whatever the answering style.
  case speakAloud(String)
  case wordings(turn: TurnID, rewrites: [String], ruleIssues: Set<RewriteRuleIssue>)
  case verdict(turn: TurnID, FaithfulnessVerdict)
  case countdownElapsed(turn: TurnID)
  /// Any touch, key or switch press that is not one of the other events.
  case touched
  /// An app wording now reads differently on screen (edited or reworded), so
  /// Speak and Show large must use what is shown.
  case replaceWording(rewrite: Int, text: String)
  case speak(rewrite: Int?)
  case showLarge(rewrite: Int?)
  case closeLarge
  case iSaidIt
  case quickReply(String, QuickReplyKind)
  case speechFinished
  case stopVoice
  case thatWasWrong
  // Settings
  case settingsChanged(ConversationSettings)
  case assistiveTechnology(isRunning: Bool)
}

/// Work for the adapters. The microphone is not an effect: it follows
/// ``ConversationSession/microphone``.
public enum SessionEffect: Hashable, Sendable {
  case transcribe(turn: TurnID)
  case cancelWork(turn: TurnID)
  case compose(turn: TurnID, ownWords: String)
  case judge(turn: TurnID, FaithfulnessRequest)
  case startCountdown(turn: TurnID, seconds: TimeInterval)
  case cancelCountdown
  case speak(String, automatically: Bool)
  case stopSpeaking
  case summarize(PartnerSummaryLifecycle.Request)
  /// Stores the summary, replacing an earlier one of the same conversation.
  case saveSummary(PartnerSummaryRecord)
}

/// How often the heard words were used as they were, not corrected or dropped.
/// Counts only: no words are kept.
public struct HeardTextAcceptance: Hashable, Codable, Sendable {
  public private(set) var accepted = 0
  public private(set) var total = 0

  public init() {}

  /// `nil` before anything was heard.
  public var rate: Double? { total == 0 ? nil : Double(accepted) / Double(total) }

  mutating func count(isAccepted: Bool) {
    total += 1
    if isAccepted { accepted += 1 }
  }
}

/// The conversation session: a pure state machine. Feed it events, run the
/// effects it returns. Results carry a turn ID and stale ones are dropped
/// (NFR-013).
public struct ConversationSession: Hashable, Sendable {
  /// "That was wrong" marks that switch the session to Choose.
  public static let wrongLimit = 3

  public private(set) var phase = ConversationPhase.none
  public private(set) var answer = AnswerPhase.idle
  public private(set) var questions: [AskedQuestion] = []
  public private(set) var settings: ConversationSettings
  /// The mode in force: the setting, limited to what this build offers.
  public private(set) var mode: ConversationMode = .choose
  public private(set) var partner = PartnerSummaryLifecycle()
  public private(set) var turn: TurnID = 0
  public private(set) var isAssistiveTechnologyRunning = false
  /// The aside being spoken; the answer being spoken is in ``answer``.
  public private(set) var aside: String?
  public let availableModes: Set<ConversationMode>
  public let language: LanguageTag
  private let gate: AutoSpeakGate

  private var phaseBeforeEndAsk = ConversationPhase.listening
  /// Whether anything was said or heard since the conversation started.
  public private(set) var hasContent = false
  private var wrongCount = 0
  public private(set) var acceptance = HeardTextAcceptance()
  private var countedTurn: TurnID?
  private var nextQuestionID = 0
  private var lastSpoken: String?
  private var ownTurns: [String] = []
  private var turnSpeaker = SpeakerCheck.openedByTouch
  private var pendingWordings: Wordings?

  public init(
    language: LanguageTag,
    settings: ConversationSettings = ConversationSettings(),
    availableModes: Set<ConversationMode> = [.choose],
    gate: AutoSpeakGate = AutoSpeakGate()
  ) {
    self.language = language
    self.settings = settings
    self.availableModes = availableModes.union([.choose])
    self.gate = gate
    mode = allowedMode(settings)
  }

  // MARK: Derived

  public var moment: AnswerMoment {
    switch answer {
    case .idle:
      if aside != nil { return .speaking }
      return questions.isEmpty ? .listen : .theyAsk
    case .capturing: return .hearing
    case .transcribing, .composing, .judging: return .composing
    case .choosing, .countdown, .showingLarge: return .pick
    case .speaking: return .speaking
    case .said: return .after
    case .nothingHeard: return .nothingHeard
    }
  }

  public var isVocalisSpeaking: Bool {
    if aside != nil { return true }
    if case .speaking = answer { return true }
    return false
  }

  public var microphone: MicrophoneUse {
    let isConversationListening =
      phase == .listening
      || (phase == .askingEnd && phaseBeforeEndAsk == .listening)
    if isVocalisSpeaking { return isConversationListening ? .heldForSpeech : .off }
    if isConversationListening { return .conversation }
    return answer == .capturing ? .answerOnly : .off
  }

  // MARK: Reducer

  public mutating func handle(_ event: SessionEvent) -> [SessionEffect] {
    var effects: [SessionEffect] = []
    // Any action of the user stops a countdown; results and other people do not.
    if case .countdown(let wordings, _) = answer, Self.isUserAction(event) {
      answer = .choosing(wordings)
      effects.append(.cancelCountdown)
    }
    countAcceptance(of: event)

    switch event {
    case .openSetup:
      if phase == .none { phase = .setup }
    case .start(let id):
      guard phase == .none || phase == .setup || phase == .ended else { break }
      abandonTurn(&effects)
      phase = .listening
      questions = []
      ownTurns = []
      hasContent = false
      wrongCount = 0
      lastSpoken = nil
      mode = allowedMode(settings)
      partner.begin(conversationID: id)
    case .pause:
      // The end question keeps listening, so it can be paused too.
      guard phase == .listening || (phase == .askingEnd && phaseBeforeEndAsk == .listening)
      else { break }
      pauseListening(&effects)
      // A pause is a chance to catch the summary up before anything is cleared.
      refreshSummary(&effects)
    case .resume:
      if phase == .paused { phase = .listening }
    case .askEnd:
      guard phase == .listening || phase == .paused else { break }
      // Nothing said: nothing to lose and nothing to save.
      if !hasContent {
        abandonTurn(&effects)
        _ = partner.end()
        phase = .none
      } else {
        phaseBeforeEndAsk = phase
        phase = .askingEnd
        refreshSummary(&effects)
      }
    case .goBack:
      if phase == .askingEnd { phase = phaseBeforeEndAsk }
    case .confirmEnd:
      guard phase == .askingEnd else { break }
      abandonTurn(&effects)
      stopSpeech(&effects)
      questions = []
      ownTurns = []
      lastSpoken = nil
      save(partner.end(), &effects)
      phase = .ended
    case .finish:
      guard phase == .ended || phase == .setup else { break }
      abandonTurn(&effects)
      phase = .none
    case .openMessage:
      if phase == .none { phase = .message }
    case .closeMessage:
      guard phase == .message else { break }
      abandonTurn(&effects)
      questions = []
      phase = .none
    case .clearWhatWasSaid:
      clearOthers(&effects)
    case .leftForeground:
      pauseListening(&effects)
    case .deviceLocked, .awayTooLong:
      pauseListening(&effects)
      clearOthers(&effects)

    case .partnerLine(let text, let isQuestion):
      // Half-duplex: what arrives while Vocalis speaks is its own voice.
      guard microphone == .conversation else { break }
      hasContent = true
      if let request = partner.add(text) { effects.append(.summarize(request)) }
      if case .said = answer { answer = .idle }
      if isQuestion {
        // A newer question replaces the older one unless the user has started
        // to answer; then they wait together.
        if answer == .idle { questions = [] }
        nextQuestionID += 1
        questions.append(AskedQuestion(id: nextQuestionID, text: text))
      }
    case .partnerAsked(let text):
      guard phase == .listening, answer == .idle, !questions.contains(where: { $0.text == text })
      else { break }
      nextQuestionID += 1
      questions = [AskedQuestion(id: nextQuestionID, text: text)]
    case .notForMe:
      if !isVocalisSpeaking { questions = [] }
    case .thatWasMe(let text):
      questions.removeAll { $0.text == text }
    case .summaryReady(let text, let generation):
      partner.receive(text, generation: generation)

    case .answerByVoice:
      guard !settings.cannotTalkNow, phase != .setup, phase != .askingEnd else { break }
      // The same button ends the turn.
      if answer == .capturing {
        closeTurn(&effects)
      } else {
        stopSpeech(&effects)
        openTurn(speaker: .openedByTouch, &effects)
      }
    case .userSpeechStarted(let speaker):
      guard mode == .live, microphone == .conversation, Self.canStartByVoice(answer) else { break }
      openTurn(speaker: speaker, &effects)
    case .turnClosed:
      if answer == .capturing { closeTurn(&effects) }
    case .cancel:
      switch answer {
      case .capturing, .transcribing, .composing, .judging, .choosing, .showingLarge,
        .nothingHeard:
        abandonTurn(&effects)
      default: break
      }
    case .transcript(let id, let text, let recognition):
      guard id == turn, answer == .transcribing else { break }
      if text.allSatisfy(\.isWhitespace) {
        answer = .nothingHeard
      } else {
        hasContent = true
        answer = .composing
        pendingWordings = Wordings(
          ownWords: text, rewrites: [], ruleIssues: [], recognition: recognition,
          speaker: turnSpeaker)
        effects.append(.compose(turn: turn, ownWords: text))
      }
    case .showOtherWays(let text):
      guard !text.allSatisfy(\.isWhitespace) else { break }
      abandonTurn(&effects)
      turn += 1
      hasContent = true
      answer = .composing
      pendingWordings = Wordings(
        ownWords: text, rewrites: [], ruleIssues: [], recognition: .typed,
        speaker: .openedByTouch)
      effects.append(.compose(turn: turn, ownWords: text))
    case .speakAsTyped(let text):
      guard !text.allSatisfy(\.isWhitespace) else { break }
      abandonTurn(&effects)
      deliver(text, &effects)
    case .speakAloud(let text):
      guard !text.allSatisfy(\.isWhitespace) else { break }
      abandonTurn(&effects)
      deliver(text, &effects, forceAloud: true)
    case .wordings(let id, let rewrites, let ruleIssues):
      guard id == turn, answer == .composing, var wordings = pendingWordings else { break }
      wordings.rewrites = rewrites
      wordings.ruleIssues = ruleIssues
      pendingWordings = nil
      if mode == .choose {
        answer = .choosing(wordings)
      } else if let best = rewrites.first {
        answer = .judging(wordings)
        effects.append(
          .judge(
            turn: turn,
            FaithfulnessRequest(
              heard: wordings.ownWords, rewrite: best, language: language,
              recentOwnTurns: ownTurns)))
      } else {
        decide(wordings, verdict: nil, &effects)
      }
    case .verdict(let id, let verdict):
      guard id == turn, case .judging(let wordings) = answer else { break }
      decide(wordings, verdict: verdict, &effects)
    case .countdownElapsed(let id):
      guard id == turn, case .countdown(let wordings, let countdown) = answer else { break }
      speakAutomatically(countdown.speech.choice, wordings, &effects)
    case .touched:
      break

    case .replaceWording(let index, let text):
      guard !text.allSatisfy(\.isWhitespace) else { break }
      switch answer {
      case .choosing(var wordings) where wordings.rewrites.indices.contains(index):
        wordings.rewrites[index] = text
        answer = .choosing(wordings)
      case .showingLarge(let shown, var wordings?) where wordings.rewrites.indices.contains(index):
        wordings.rewrites[index] = text
        answer = .showingLarge(shown, wordings)
      default: break
      }
    case .speak(let index):
      guard let text = chosenText(index) else { break }
      deliver(text, &effects, forceAloud: true)
    case .showLarge(let index):
      if case .choosing(let wordings) = answer, let text = chosenText(index) {
        stopSpeech(&effects)
        answer = .showingLarge(text, wordings)
      }
    case .closeLarge:
      if case .showingLarge(_, let wordings) = answer {
        answer = wordings.map { .choosing($0) } ?? .idle
      }
    case .iSaidIt:
      guard case .showingLarge(let text, _) = answer else { break }
      remember(text)
      questions = []
      answer = .said(text)
    case .quickReply(let text, let kind):
      guard !text.allSatisfy(\.isWhitespace) else { break }
      if settings.primaryReplyAction == .showLarge {
        // Shown to read out; nothing is spoken and a turn in progress stays.
        guard Self.isBetweenTurns(answer) else { break }
        stopSpeech(&effects)
        answer = .showingLarge(text, nil)
      } else if kind == .answer {
        abandonTurn(&effects)
        deliver(text, &effects)
      } else {
        stopSpeech(&effects)
        hasContent = true
        aside = text
        if case .said = answer { answer = .idle }
        effects.append(.speak(text, automatically: false))
      }
    case .speechFinished:
      aside = nil
      if case .speaking(let text) = answer { answer = .said(text) }
    case .stopVoice:
      stopSpeech(&effects)
    case .thatWasWrong:
      wrongCount += 1
      if wrongCount >= Self.wrongLimit { mode = .choose }

    case .settingsChanged(let new):
      let previous = settings
      settings = new
      if new.mode != previous.mode || new.confirmedModes != previous.confirmedModes {
        mode = allowedMode(new)
        // Switching back starts a new count of marks.
        wrongCount = 0
      }
      if new.cannotTalkNow, answer == .capturing { abandonTurn(&effects) }
    case .assistiveTechnology(let isRunning):
      isAssistiveTechnologyRunning = isRunning
      if isRunning, case .countdown(let wordings, _) = answer {
        answer = .choosing(wordings)
        effects.append(.cancelCountdown)
      }
    }
    return effects
  }

  // MARK: Helpers

  private func allowedMode(_ settings: ConversationSettings) -> ConversationMode {
    let wanted = settings.mode
    guard wanted != .choose, availableModes.contains(wanted),
      settings.confirmedModes.contains(wanted)
    else { return .choose }
    return wanted
  }

  /// One count per heard turn, from what the user does with the wordings.
  private mutating func countAcceptance(of event: SessionEvent) {
    guard case .choosing(let wordings) = answer, wordings.recognition != .typed,
      countedTurn != turn
    else { return }
    let isAccepted: Bool
    switch event {
    case .speak(let index), .showLarge(let index):
      guard chosenText(index) != nil else { return }
      isAccepted = true
    case .showOtherWays(let text), .speakAsTyped(let text):
      // The same words again, or nothing, is not a correction.
      guard text != wordings.ownWords, !text.allSatisfy(\.isWhitespace) else { return }
      isAccepted = false
    case .cancel:
      isAccepted = false
    default: return
    }
    countedTurn = turn
    acceptance.count(isAccepted: isAccepted)
  }

  private static func isUserAction(_ event: SessionEvent) -> Bool {
    switch event {
    case .partnerLine, .partnerAsked, .summaryReady, .userSpeechStarted, .turnClosed, .transcript,
      .wordings,
      .verdict, .countdownElapsed, .speechFinished, .assistiveTechnology:
      false
    default: true
    }
  }

  private static func isBetweenTurns(_ answer: AnswerPhase) -> Bool {
    switch answer {
    case .idle, .said, .nothingHeard: true
    default: false
    }
  }

  /// Live keeps listening, so a new sentence replaces what was on offer.
  private static func canStartByVoice(_ answer: AnswerPhase) -> Bool {
    switch answer {
    case .idle, .said, .nothingHeard, .choosing: true
    default: false
    }
  }

  private mutating func openTurn(speaker: SpeakerCheck, _ effects: inout [SessionEffect]) {
    abandonTurn(&effects)
    turn += 1
    turnSpeaker = speaker
    answer = .capturing
  }

  private mutating func closeTurn(_ effects: inout [SessionEffect]) {
    answer = .transcribing
    effects.append(.transcribe(turn: turn))
  }

  /// Drops the turn in progress. A late result for it no longer matches.
  private mutating func abandonTurn(_ effects: inout [SessionEffect]) {
    switch answer {
    case .capturing, .transcribing, .composing, .judging:
      effects.append(.cancelWork(turn: turn))
    case .countdown:
      effects.append(.cancelCountdown)
    case .speaking:
      stopSpeech(&effects)
    default: break
    }
    pendingWordings = nil
    answer = .idle
  }

  private mutating func stopSpeech(_ effects: inout [SessionEffect]) {
    guard isVocalisSpeaking else { return }
    aside = nil
    if case .speaking(let text) = answer { answer = .said(text) }
    effects.append(.stopSpeaking)
  }

  private mutating func pauseListening(_ effects: inout [SessionEffect]) {
    // Listening never resumes by itself.
    if phase == .listening { phase = .paused }
    if phase == .askingEnd { phaseBeforeEndAsk = .paused }
    switch answer {
    case .capturing: abandonTurn(&effects)
    case .countdown(let wordings, _):
      answer = .choosing(wordings)
      effects.append(.cancelCountdown)
    default: break
    }
  }

  private mutating func refreshSummary(_ effects: inout [SessionEffect]) {
    if let request = partner.refresh() { effects.append(.summarize(request)) }
  }

  private mutating func clearOthers(_ effects: inout [SessionEffect]) {
    questions = []
    save(partner.clearLines(), &effects)
  }

  private func save(_ record: PartnerSummaryRecord?, _ effects: inout [SessionEffect]) {
    if let record, settings.isHistoryEnabled { effects.append(.saveSummary(record)) }
  }

  private func chosenText(_ rewrite: Int?) -> String? {
    guard case .choosing(let wordings) = answer else { return nil }
    guard let rewrite else { return wordings.ownWords }
    return wordings.rewrites.indices.contains(rewrite) ? wordings.rewrites[rewrite] : nil
  }

  /// The user's tap. Spoken, or shown large for someone who says it themselves
  /// unless the tap was on Speak.
  private mutating func deliver(
    _ text: String, _ effects: inout [SessionEffect], forceAloud: Bool = false
  ) {
    stopSpeech(&effects)
    pendingWordings = nil
    hasContent = true
    if !forceAloud, settings.primaryReplyAction == .showLarge {
      answer = .showingLarge(text, nil)
      return
    }
    startSpeaking(text, automatically: false, &effects)
  }

  private mutating func startSpeaking(
    _ text: String, automatically: Bool, _ effects: inout [SessionEffect]
  ) {
    remember(text)
    questions = []
    answer = .speaking(text)
    effects.append(.speak(text, automatically: automatically))
  }

  private mutating func remember(_ text: String) {
    hasContent = true
    lastSpoken = text
    ownTurns = Array((ownTurns + [text]).suffix(FaithfulnessRequest.maximumOwnTurns))
  }

  private mutating func speakAutomatically(
    _ choice: SpokenChoice, _ wordings: Wordings, _ effects: inout [SessionEffect]
  ) {
    let text = choice == .rewrite ? wordings.rewrites.first : wordings.ownWords
    guard let text else {
      answer = .choosing(wordings)
      return
    }
    stopSpeech(&effects)
    startSpeaking(text, automatically: true, &effects)
  }

  private mutating func decide(
    _ wordings: Wordings, verdict: FaithfulnessVerdict?, _ effects: inout [SessionEffect]
  ) {
    let input = AutoSpeakTurn(
      mode: mode, heard: wordings.ownWords, rewrite: wordings.rewrites.first,
      ruleIssues: wordings.ruleIssues, recognition: wordings.recognition,
      speaker: wordings.speaker,
      isRepeatOfLastSpoken: lastSpoken != nil
        && (lastSpoken == wordings.ownWords || lastSpoken == wordings.rewrites.first),
      isAppSpeechPlaying: isVocalisSpeaking,
      isAssistiveTechnologyRunning: isAssistiveTechnologyRunning)
    var shown = wordings
    let timed: TimedSpeech?
    switch gate.decide(input, verdict: verdict, settings: settings) {
    case .speakRewrite(let delay):
      timed = TimedSpeech(choice: .rewrite, delay: delay)
    case .speakOwnWords(let delay, let reasons):
      shown.doubts = reasons
      timed = TimedSpeech(choice: .ownWords, delay: delay)
    case .choose(let reasons, let then):
      shown.doubts = reasons
      timed = then
    }
    guard let timed else {
      answer = .choosing(shown)
      return
    }
    if timed.delay <= 0 {
      speakAutomatically(timed.choice, shown, &effects)
    } else {
      answer = .countdown(shown, Countdown(speech: timed))
      effects.append(.startCountdown(turn: turn, seconds: timed.delay))
    }
  }
}
