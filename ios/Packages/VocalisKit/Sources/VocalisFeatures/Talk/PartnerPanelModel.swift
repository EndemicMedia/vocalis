import VocalisConversation

/// What the panel facing the other person says (`20` section 6.2.15). The list
/// is closed: only fixed lines and sentences the user has committed to
/// (principle 13).
public enum PartnerPanelModel: Equatable, Sendable {
  case forYou
  case listening
  case choosing
  case paused
  case sentence(String)
  case footerOnly

  public init(phase: ConversationPhase, moment: AnswerMoment, committed: String?) {
    switch phase {
    // A sentence can be typed or shown with no conversation running.
    case .none: self = committed.map(Self.sentence) ?? .forYou
    case .setup: self = .forYou
    case .ended, .message: self = .footerOnly
    case .paused:
      // What was already said gives way to the pause; a sentence in use does not.
      self = moment == .after ? .paused : committed.map(Self.sentence) ?? .paused
    case .listening, .askingEnd:
      self = committed.map(Self.sentence) ?? Self.stateLine(moment)
    }
  }

  /// `shown` is a sentence on Show large that the session is not itself showing.
  public init(session: ConversationSession, shown: String? = nil) {
    // The end question keeps what listening was doing before it.
    let isPausedBehindQuestion =
      session.phase == .askingEnd && session.microphone != .conversation
      && session.microphone != .heldForSpeech
    self.init(
      phase: isPausedBehindQuestion ? .paused : session.phase,
      moment: session.moment,
      committed: shown ?? session.aside ?? session.answer.committedSentence)
  }

  private static func stateLine(_ moment: AnswerMoment) -> Self {
    switch moment {
    case .listen, .theyAsk, .after: .listening
    case .hearing, .composing, .pick, .speaking, .nothingHeard: .choosing
    }
  }

  public static func footer(_ strings: TalkStrings) -> String {
    strings(
      "I use this iPad to speak. It listens while we talk; no audio is kept.",
      "Uso este iPad para falar. Ele escuta enquanto conversamos; nenhum áudio é guardado.")
  }

  /// The large text; `nil` when only the footer shows.
  public func text(_ strings: TalkStrings) -> String? {
    switch self {
    case .forYou: strings("This side is for you.", "Este lado é para você.")
    case .listening: strings("I am listening.", "Estou ouvindo.")
    case .choosing:
      strings(
        "Give me a moment. I am choosing my words.",
        "Um momento. Estou escolhendo minhas palavras.")
    case .paused: strings("Listening is paused.", "A escuta está pausada.")
    case .sentence(let sentence): sentence
    case .footerOnly: nil
    }
  }
}

extension AnswerPhase {
  /// Spoken, being spoken or shown large. Never a draft or a wording not picked.
  var committedSentence: String? {
    switch self {
    case .showingLarge(let text, _), .speaking(let text), .said(let text): text
    case .idle, .capturing, .transcribing, .composing, .judging, .choosing, .countdown,
      .nothingHeard:
      nil
    }
  }
}
