import Foundation
import Testing
import VocalisContracts
import VocalisConversation

private let trusted = RecognitionTrust.recognised(STTConfidence(value: 0.95, source: .model))

private func settings(_ mode: ConversationMode) -> ConversationSettings {
  ConversationSettings(
    answeringStyle: .vocalisSpeaks, mode: mode, confirmedModes: [.quick, .live])
}

private func started(_ mode: ConversationMode = .choose) -> ConversationSession {
  var session = ConversationSession(
    language: .english, settings: settings(mode), availableModes: [.choose, .quick, .live])
  _ = session.handle(.start(conversationID: UUID()))
  return session
}

/// A heard answer, up to the wordings on offer.
private func hear(_ session: inout ConversationSession) {
  _ = session.handle(.answerByVoice)
  _ = session.handle(.turnClosed)
  _ = session.handle(.transcript(turn: session.turn, text: "no thanks", recognition: trusted))
  _ = session.handle(
    .wordings(turn: session.turn, rewrites: ["No, thank you."], ruleIssues: []))
}

@Suite("Answer feedback")
struct AnswerFeedbackTests {
  @Test(arguments: [
    (ConversationMode.quick, 2, ConversationMode.quick),
    (.quick, 3, .choose),
    (.live, 2, .live),
    (.live, 3, .choose),
    (.choose, 3, .choose),
  ])
  func wrongMarksSwitchToChooseAtThree(
    start: ConversationMode, marks: Int, expected: ConversationMode
  ) {
    var session = started(start)
    for _ in 0..<marks { _ = session.handle(.thatWasWrong) }
    #expect(session.mode == expected)
  }

  @Test func switchingBackStartsANewCount() {
    var session = started(.quick)
    for _ in 0..<3 { _ = session.handle(.thatWasWrong) }
    _ = session.handle(.settingsChanged(settings(.choose)))
    _ = session.handle(.settingsChanged(settings(.quick)))
    _ = session.handle(.thatWasWrong)
    #expect(session.mode == .quick)
  }

  @Test(arguments: [
    (SessionEvent.speak(rewrite: nil), 1, 1),
    (.speak(rewrite: 0), 1, 1),
    (.showLarge(rewrite: nil), 1, 1),
    (.showOtherWays("no, thanks a lot"), 0, 1),
    (.speakAsTyped("not now"), 0, 1),
    (.cancel, 0, 1),
    (.showOtherWays("no thanks"), 0, 0),
    (.speak(rewrite: 7), 0, 0),
    (.touched, 0, 0),
  ])
  func heardWordsAreCounted(event: SessionEvent, accepted: Int, total: Int) {
    var session = started()
    hear(&session)
    _ = session.handle(event)
    #expect(session.acceptance.accepted == accepted)
    #expect(session.acceptance.total == total)
  }

  @Test func oneTurnCountsOnce() {
    var session = started()
    hear(&session)
    _ = session.handle(.showLarge(rewrite: nil))
    _ = session.handle(.closeLarge)
    _ = session.handle(.speak(rewrite: nil))
    #expect(session.acceptance.total == 1)
    #expect(session.acceptance.rate == 1)
  }

  @Test func typedWordsAreNotCounted() {
    var session = started()
    _ = session.handle(.showOtherWays("water"))
    _ = session.handle(.wordings(turn: session.turn, rewrites: [], ruleIssues: []))
    _ = session.handle(.speak(rewrite: nil))
    #expect(session.acceptance.total == 0)
    #expect(session.acceptance.rate == nil)
  }
}
