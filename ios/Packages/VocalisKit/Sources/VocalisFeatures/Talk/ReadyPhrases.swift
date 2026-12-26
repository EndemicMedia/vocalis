import VocalisConversation

/// The groups of "Say a phrase", in the order shown (`20` section 6.2.11).
enum ReadyPhraseGroup: String, CaseIterable {
  case favourites, slowItDown, needTime, setLimit, leaving, cameOutWrong, help
}

/// Ready sentences for clarifying, pausing, leaving, repairing and slowing
/// down. None needs a model. At most six to a group.
extension TalkStrings {
  func title(_ group: ReadyPhraseGroup) -> String {
    switch group {
    case .favourites: self("Favourites", "Favoritas")
    case .slowItDown: self("Slow it down", "Ir com calma")
    case .needTime: self("I need time", "Preciso de tempo")
    case .setLimit: self("Set a limit", "Colocar um limite")
    case .leaving: self("Leaving", "Ir embora")
    case .cameOutWrong: self("That came out wrong", "Saiu errado")
    case .help: self("Help", "Ajuda")
    }
  }

  /// The ready sentences of a group. Favourites are the user's, so none here.
  func readyPhrases(_ group: ReadyPhraseGroup) -> [TalkPhrase] {
    switch group {
    case .favourites: []
    case .slowItDown: [hearYou, slowDown, pause, notComfortable, goNow, needHelp]
    case .needTime:
      [
        phrase("minute", "I need a minute.", "Preciso de um minuto."),
        phrase("give-time", "Please give me time.", "Por favor, me dê um tempo."),
        phrase("think", "Let me think about it.", "Deixa eu pensar sobre isso."),
        phrase("writing", "I am writing my answer.", "Estou escrevendo minha resposta."),
        phrase("later", "Can we talk about this later?", "Podemos falar sobre isso depois?"),
      ]
    case .setLimit:
      [
        notComfortable,
        phrase("not-that", "I do not want to talk about that.", "Não quero falar sobre isso."),
        phrase("stop", "Please stop.", "Por favor, pare."),
        phrase("not-now", "Not now, please.", "Agora não, por favor."),
        phrase("one-at-a-time", "One person at a time, please.", "Um de cada vez, por favor."),
      ]
    case .leaving:
      [
        goNow,
        phrase("leaving-now", "I am leaving now.", "Vou sair agora."),
        phrase("another-time", "We can talk another time.", "Podemos conversar em outra hora."),
        phrase("goodbye", "Goodbye.", "Tchau."),
      ]
    case .cameOutWrong:
      [
        phrase("came-out-wrong", "That came out wrong.", "Isso saiu errado."),
        phrase(
          "harsher", "That came out harsher than I meant.", "Saiu mais duro do que eu queria."),
        phrase("not-meant", "I did not mean it like that.", "Não foi isso que eu quis dizer."),
        phrase("say-again", "Let me say that again.", "Deixa eu dizer de novo."),
      ]
    case .help:
      [
        needHelp,
        TalkPhrase(id: "another-way", text: sayItAnotherWay),
        phrase("what-mean", "What do you mean?", "O que você quer dizer?"),
        phrase("not-understood", "I did not understand.", "Eu não entendi."),
        phrase("write-it", "Please write it down.", "Escreva, por favor."),
      ]
    }
  }

  /// Shown to the other person, never spoken.
  /// Said aloud so the other person knows. Draft wording until the owner approves it.
  var spokenNotice: String {
    self(
      "I use an app that writes down what you say, to help me answer.",
      "Uso um aplicativo que escreve o que você diz, para me ajudar a responder.")
  }

  var notices: [(id: String, label: String, sentence: String)] {
    [
      (
        "talk-ready-show-about",
        self(
          "Show: I use this app to follow conversations.",
          "Mostrar: Uso este aplicativo para acompanhar conversas."),
        self(
          "I use this app to follow conversations.",
          "Uso este aplicativo para acompanhar conversas.")
      ),
      (
        "talk-ready-show-notice",
        self("Show: Please give me time.", "Mostrar: Preciso de um tempo."),
        self("Please give me time.", "Por favor, me dê um tempo.")
      ),
      (
        "talk-ready-show-will-type",
        self("Show: I can hear you. I will type.", "Mostrar: Eu ouço você. Vou digitar."),
        iWillType
      ),
    ]
  }

  private var hearYou: TalkPhrase { phrase("hear-you", "I hear you.", "Estou ouvindo você.") }
  private var slowDown: TalkPhrase {
    phrase("slow-down", "Can we slow down, please?", "Podemos ir mais devagar?")
  }
  private var pause: TalkPhrase {
    phrase("pause", "Can we pause for a minute?", "Podemos parar um minuto?")
  }
  private var notComfortable: TalkPhrase {
    phrase("not-ok", "I am not comfortable with that.", "Não me sinto bem com isso.")
  }
  private var goNow: TalkPhrase { phrase("leave", "I have to go now.", "Preciso ir agora.") }
  private var needHelp: TalkPhrase {
    phrase("help", "I need help, please.", "Preciso de ajuda, por favor.")
  }

  private func phrase(_ id: String, _ english: String, _ portuguese: String) -> TalkPhrase {
    TalkPhrase(id: id, text: self(english, portuguese))
  }
}
