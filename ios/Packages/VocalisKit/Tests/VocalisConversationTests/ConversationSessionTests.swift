import Foundation
import Testing
import VocalisContracts
import VocalisConversation
import VocalisTestSupport

private let trusted = RecognitionTrust.recognised(STTConfidence(value: 0.95, source: .model))
private let secret = "My test results came back and I am worried about them"

private func quickSettings(
  _ behaviour: UnsureBehaviour = .showChoices, mode: ConversationMode = .quick
) -> ConversationSettings {
  ConversationSettings(
    answeringStyle: .vocalisSpeaks, mode: mode, confirmedModes: [.quick, .live],
    quickUnsure: behaviour, liveUnsure: behaviour)
}

private func started(
  _ settings: ConversationSettings = ConversationSettings(answeringStyle: .vocalisSpeaks)
) -> ConversationSession {
  var session = ConversationSession(
    language: .english, settings: settings, availableModes: [.choose, .quick, .live])
  _ = session.handle(.start(conversationID: UUID()))
  return session
}

/// Answer by voice up to the wordings.
@discardableResult
private func answer(
  _ session: inout ConversationSession, heard: String = "no thanks",
  rewrite: [String] = ["No, thank you."]
) -> [SessionEffect] {
  _ = session.handle(.answerByVoice)
  _ = session.handle(.turnClosed)
  _ = session.handle(.transcript(turn: session.turn, text: heard, recognition: trusted))
  return session.handle(.wordings(turn: session.turn, rewrites: rewrite, ruleIssues: []))
}

private func spoken(_ effects: [SessionEffect]) -> [String] {
  effects.compactMap { if case .speak(let text, _) = $0 { text } else { nil } }
}

@Suite("Conversation session moments")
struct SessionMomentTests {
  @Test func nothingListensAtLaunch() {
    let session = ConversationSession(language: .english)
    #expect(session.phase == .none)
    #expect(session.microphone == .off)
    #expect(session.mode == .choose)
  }

  @Test func theFiveMoments() {
    var session = started()
    #expect(session.moment == .listen)
    _ = session.handle(.partnerLine("Are you free on Friday?", isQuestion: true))
    #expect(session.moment == .theyAsk)
    _ = session.handle(.answerByVoice)
    #expect(session.moment == .hearing)
    #expect(session.handle(.answerByVoice) == [.transcribe(turn: session.turn)])
    #expect(session.moment == .composing)
    _ = session.handle(.transcript(turn: session.turn, text: "no", recognition: trusted))
    _ = session.handle(.wordings(turn: session.turn, rewrites: ["No."], ruleIssues: []))
    #expect(session.moment == .pick)
    #expect(spoken(session.handle(.speak(rewrite: 0))) == ["No."])
    #expect(session.moment == .speaking)
    #expect(session.questions.isEmpty)
    _ = session.handle(.speechFinished)
    #expect(session.moment == .after)
    _ = session.handle(.partnerLine("Fine.", isQuestion: false))
    #expect(session.moment == .listen)
  }

  @Test func theAnswerZoneNeverChangesUnderTheUsersFinger() {
    var session = started()
    _ = session.handle(.partnerLine("Friday?", isQuestion: true))
    answer(&session)
    let before = session.answer
    _ = session.handle(.partnerLine("Or Saturday?", isQuestion: true))
    #expect(session.answer == before)
    #expect(session.questions.map(\.text) == ["Friday?", "Or Saturday?"])
  }

  @Test func aNewerQuestionReplacesOneNotBeingAnswered() {
    var session = started()
    _ = session.handle(.partnerLine("Friday?", isQuestion: true))
    _ = session.handle(.partnerLine("Saturday?", isQuestion: true))
    #expect(session.questions.map(\.text) == ["Saturday?"])
    _ = session.handle(.notForMe)
    #expect(session.moment == .listen)
  }

  @Test func asidesLeaveTheQuestionAndTheTurnAlone() {
    var session = started()
    _ = session.handle(.partnerLine("Friday?", isQuestion: true))
    answer(&session)
    let wordings = session.answer
    #expect(spoken(session.handle(.quickReply("I need a moment", .aside))) == ["I need a moment"])
    #expect(session.answer == wordings)
    #expect(session.questions.count == 1)
    _ = session.handle(.speechFinished)
    #expect(session.moment == .pick)
    #expect(spoken(session.handle(.quickReply("Yes.", .answer))) == ["Yes."])
    #expect(session.questions.isEmpty)
  }

  @Test func microphoneIsHeldWhileVocalisSpeaksAndItsVoiceIsNotCaptioned() {
    var session = started()
    _ = session.handle(.quickReply("Yes.", .answer))
    #expect(session.microphone == .heldForSpeech)
    _ = session.handle(.partnerLine("Yes?", isQuestion: true))
    #expect(session.partner.lines.isEmpty)
    #expect(session.handle(.stopVoice) == [.stopSpeaking])
    #expect(session.microphone == .conversation)
  }

  @Test func lateResultsForACancelledTurnAreDropped() {
    var session = started()
    _ = session.handle(.answerByVoice)
    _ = session.handle(.turnClosed)
    let old = session.turn
    #expect(session.handle(.cancel) == [.cancelWork(turn: old)])
    _ = session.handle(.answerByVoice)
    _ = session.handle(.turnClosed)
    #expect(session.handle(.transcript(turn: old, text: "old", recognition: trusted)).isEmpty)
    #expect(session.moment == .composing)
    _ = session.handle(.transcript(turn: session.turn, text: " ", recognition: trusted))
    #expect(session.moment == .nothingHeard)
  }

  @Test func someoneWhoSpeaksForThemselvesGetsShowLarge() {
    var session = started(ConversationSettings(answeringStyle: .iSayIt))
    _ = session.handle(.partnerLine("Friday?", isQuestion: true))
    #expect(session.handle(.quickReply("Yes.", .answer)).isEmpty)
    #expect(session.moment == .pick)
    _ = session.handle(.iSaidIt)
    #expect(session.moment == .after)
    #expect(session.questions.isEmpty)
    answer(&session)
    _ = session.handle(.showLarge(rewrite: 0))
    _ = session.handle(.closeLarge)
    #expect(spoken(session.handle(.speak(rewrite: nil))) == ["no thanks"])
  }

  @Test func answerByVoiceWhilePausedTurnsTheMicrophoneOnForThatAnswerOnly() {
    var session = started()
    _ = session.handle(.pause)
    #expect(session.microphone == .off)
    _ = session.handle(.answerByVoice)
    #expect(session.microphone == .answerOnly)
    _ = session.handle(.turnClosed)
    #expect(session.microphone == .off)
    #expect(session.phase == .paused)
  }

  @Test func leavingPausesAndNeverResumesByItself() {
    var session = started()
    _ = session.handle(.answerByVoice)
    _ = session.handle(.leftForeground)
    #expect(session.phase == .paused)
    #expect(session.microphone == .off)
    #expect(session.moment == .listen)
  }

  @Test func endAsksOnceAndNothingSaidEndsAtOnce() {
    var empty = started()
    _ = empty.handle(.askEnd)
    #expect(empty.phase == .none)

    var session = started()
    _ = session.handle(.partnerLine("Hello.", isQuestion: false))
    _ = session.handle(.askEnd)
    #expect(session.phase == .askingEnd)
    #expect(session.microphone == .conversation)
    _ = session.handle(.goBack)
    #expect(session.phase == .listening)
    _ = session.handle(.askEnd)
    _ = session.handle(.confirmEnd)
    #expect(session.phase == .ended)
    #expect(session.microphone == .off)
  }
}

@Suite("Conversation session modes")
struct SessionModeTests {
  @Test func automaticModesNeedToBeOfferedAndConfirmed() {
    let unconfirmed = started(ConversationSettings(mode: .quick))
    #expect(unconfirmed.mode == .choose)
    var unavailable = ConversationSession(language: .english, settings: quickSettings())
    _ = unavailable.handle(.start(conversationID: UUID()))
    #expect(unavailable.mode == .choose)
    #expect(started(quickSettings()).mode == .quick)
  }

  @Test func quickJudgesThenCountsDownThenSpeaks() async {
    var session = started(quickSettings())
    let effects = answer(&session)
    guard case .judge(let turn, let request) = effects.first else {
      Issue.record("no judge")
      return
    }
    let judge = ScriptedFaithfulnessJudge([.faithful])
    let verdict = await judge.judge(request)
    #expect(
      session.handle(.verdict(turn: turn, verdict)) == [.startCountdown(turn: turn, seconds: 3)])
    #expect(spoken(session.handle(.countdownElapsed(turn: turn))) == ["No, thank you."])
  }

  @Test func anyTouchStopsTheCountdown() {
    var session = started(quickSettings())
    answer(&session)
    _ = session.handle(.verdict(turn: session.turn, .faithful))
    #expect(session.handle(.touched) == [.cancelCountdown])
    #expect(session.handle(.countdownElapsed(turn: session.turn)).isEmpty)
    #expect(session.moment == .pick)
  }

  @Test func assistiveTechnologyMeansWaitingForTheUser() {
    var session = started(quickSettings(.speakOwnWords))
    _ = session.handle(.assistiveTechnology(isRunning: true))
    answer(&session)
    #expect(session.handle(.verdict(turn: session.turn, .faithful)).isEmpty)
    #expect(session.moment == .pick)
  }

  @Test func failedJudgeCountdownSpeaksOwnWords() {
    var session = started(quickSettings(.showChoicesThenSpeak(after: 5)))
    answer(&session)
    _ = session.handle(.verdict(turn: session.turn, .unsure(.timedOut)))
    #expect(spoken(session.handle(.countdownElapsed(turn: session.turn))) == ["no thanks"])
  }

  @Test func liveStartsByVoiceAndSpeaksWithoutDelayOnlyForTheVerifiedUser() {
    for (speaker, speaks) in [(SpeakerCheck.verifiedUser, true), (.unverified, false)] {
      var session = started(quickSettings(.speakOwnWords, mode: .live))
      _ = session.handle(.userSpeechStarted(speaker))
      #expect(session.moment == .hearing)
      _ = session.handle(.turnClosed)
      _ = session.handle(.transcript(turn: session.turn, text: "no thanks", recognition: trusted))
      _ = session.handle(
        .wordings(turn: session.turn, rewrites: ["No, thank you."], ruleIssues: []))
      let effects = session.handle(.verdict(turn: session.turn, .faithful))
      #expect(spoken(effects) == (speaks ? ["No, thank you."] : []))
    }
  }

  @Test func chooseDoesNotStartByVoice() {
    var session = started()
    _ = session.handle(.userSpeechStarted(.verifiedUser))
    #expect(session.moment == .listen)
  }

  @Test func threeWrongMarksSwitchToChoose() {
    var session = started(quickSettings())
    for _ in 0..<3 { _ = session.handle(.thatWasWrong) }
    #expect(session.mode == .choose)
  }
}

@Suite("Partner summary lifecycle")
struct PartnerSummaryTests {
  private func run(
    _ effects: [SessionEffect], _ session: inout ConversationSession,
    _ summarizer: FakePartnerSummarizer
  ) async {
    for case .summarize(let request) in effects {
      let text = await summarizer.summarize(
        newLines: request.lines, previous: request.previous, language: .english)
      _ = session.handle(.summaryReady(text, generation: request.generation))
    }
  }

  private func holds(_ session: ConversationSession) -> Bool {
    String(describing: session).contains(secret)
  }

  @Test func onlyTheSummaryOutlivesTheConversation() async {
    var session = started()
    let summarizer = FakePartnerSummarizer()
    _ = session.handle(.partnerLine(secret, isQuestion: true))
    for _ in 0..<3 {
      await run(session.handle(.partnerLine("and more", isQuestion: false)), &session, summarizer)
    }
    #expect(holds(session))
    _ = session.handle(.askEnd)
    let effects = session.handle(.confirmEnd)
    let records = effects.compactMap {
      if case .saveSummary(let record) = $0 { record } else { nil }
    }
    #expect(records.map(\.summary) == ["heard 4"])
    #expect(!holds(session))
  }

  @Test(arguments: [SessionEvent.clearWhatWasSaid, .deviceLocked, .awayTooLong])
  func clearingDeletesTheWordsAndDropsALateSummary(event: SessionEvent) {
    var session = started()
    var request: PartnerSummaryLifecycle.Request?
    _ = session.handle(.partnerLine(secret, isQuestion: true))
    for _ in 0..<3 {
      for case .summarize(let job) in session.handle(.partnerLine("more", isQuestion: false)) {
        request = job
      }
    }
    _ = session.handle(event)
    #expect(!holds(session))
    _ = session.handle(.summaryReady(secret, generation: request?.generation ?? -1))
    #expect(!holds(session))
    #expect(session.partner.summary == nil)
  }

  @Test func aSummaryThatCopiesALineIsRefused() {
    var lifecycle = PartnerSummaryLifecycle()
    lifecycle.begin(conversationID: UUID())
    _ = lifecycle.add(secret)
    let job = lifecycle.refresh()
    lifecycle.receive("They said: \(secret)", generation: job?.generation ?? -1)
    #expect(lifecycle.end() == nil)
    #expect(lifecycle.lines.isEmpty)
  }

  @Test func aFailedSummaryStoresNothingAboutOthers() {
    var lifecycle = PartnerSummaryLifecycle()
    lifecycle.begin(conversationID: UUID())
    _ = lifecycle.add("hello")
    let job = lifecycle.refresh()
    #expect(lifecycle.refresh() == nil)
    lifecycle.receive(nil, generation: job?.generation ?? -1)
    #expect(lifecycle.refresh() != nil)
    #expect(lifecycle.end() == nil)
  }

  @Test func aShortConversationIsSummarisedWhenEndIsAsked() async {
    var session = started()
    _ = session.handle(.partnerLine("hello", isQuestion: false))
    await run(session.handle(.askEnd), &session, FakePartnerSummarizer())
    #expect(session.handle(.confirmEnd).count == 1)
  }

  @Test func historyOffSavesNothing() async {
    var session = started(ConversationSettings(isHistoryEnabled: false))
    let summarizer = FakePartnerSummarizer()
    for _ in 0..<4 {
      await run(session.handle(.partnerLine("hello", isQuestion: false)), &session, summarizer)
    }
    _ = session.handle(.askEnd)
    #expect(session.handle(.confirmEnd).isEmpty)
  }

  @Test func theJudgeRequestCannotCarryOthersWords() {
    var session = started(quickSettings())
    _ = session.handle(.partnerLine(secret, isQuestion: true))
    let effects = answer(&session)
    #expect(!String(describing: effects).contains(secret))
  }
}
