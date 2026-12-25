import Foundation
import Testing
import VocalisContracts
import VocalisConversation

private let gate = AutoSpeakGate()
private let trusted = RecognitionTrust.recognised(STTConfidence(value: 0.95, source: .model))
private let behaviours: [UnsureBehaviour] = [
  .showChoices, .speakOwnWords, .showChoicesThenSpeak(after: 5),
]
private let verdicts: [FaithfulnessVerdict?] =
  [nil, .faithful] + JudgeFailure.allCases.map { .unsure($0) }
  + FaithfulnessIssue.allCases.map { .unfaithful([$0]) } + [.unfaithful([])]
private let ruleSets: [Set<RewriteRuleIssue>] = [[]] + RewriteRuleIssue.allCases.map { [$0] }

private func settings(
  _ behaviour: UnsureBehaviour = .showChoices, style: AnsweringStyle = .vocalisSpeaks
) -> ConversationSettings {
  ConversationSettings(
    answeringStyle: style, confirmedModes: [.quick, .live], quickUnsure: behaviour,
    liveUnsure: behaviour)
}

private func turn(
  _ mode: ConversationMode = .quick, issues: Set<RewriteRuleIssue> = [],
  recognition: RecognitionTrust = trusted, speaker: SpeakerCheck = .openedByTouch,
  rewrite: String? = "No, thank you."
) -> AutoSpeakTurn {
  AutoSpeakTurn(
    mode: mode, heard: "no thanks", rewrite: rewrite, ruleIssues: issues,
    recognition: recognition, speaker: speaker)
}

@Suite("Auto-speak decision table")
struct AutoSpeakGateTests {
  @Test func rewriteIsSpokenOnlyWhenRulesAndJudgeBothPass() {
    for behaviour in behaviours {
      for verdict in verdicts {
        for issues in ruleSets {
          let decision = gate.decide(
            turn(issues: issues), verdict: verdict, settings: settings(behaviour))
          let passes = verdict == .faithful && issues.isEmpty
          #expect((decision == .speakRewrite(after: 3)) == passes)
        }
      }
    }
  }

  @Test func countdownEndsInTheRewriteOnlyForWordingDoubt() {
    let unsure = settings(.showChoicesThenSpeak(after: 5))
    for verdict in verdicts {
      for issues in ruleSets {
        guard
          case .choose(_, let then?) = gate.decide(
            turn(issues: issues), verdict: verdict, settings: unsure)
        else { continue }
        let wordingVerdict = verdict == .faithful || verdict == .unfaithful([.wording])
        let wording = wordingVerdict && issues.isSubset(of: [.wording])
        #expect(then.choice == (wording ? .rewrite : .ownWords), "\(String(describing: verdict))")
        #expect(then.delay == 5)
      }
    }
  }

  @Test(arguments: [
    RewriteRuleIssue.numberChanged, .nameChanged, .doseOrMedicineChanged, .negationChanged,
    .addedContent,
  ])
  func ownerListedChangesAlwaysMeanOwnWords(issue: RewriteRuleIssue) {
    #expect(!AutoSpeakGate.isWordingOnly(ruleIssues: [issue], verdict: .faithful))
    #expect(!AutoSpeakGate.isWordingOnly(ruleIssues: [issue, .wording], verdict: .faithful))
  }

  @Test func judgeFailureIsNeverWording() {
    for failure in JudgeFailure.allCases {
      #expect(!AutoSpeakGate.isWordingOnly(ruleIssues: [], verdict: .unsure(failure)))
    }
    #expect(
      !AutoSpeakGate.isWordingOnly(ruleIssues: [], verdict: .unfaithful([.wording, .addedContent])))
  }

  @Test(arguments: [
    RecognitionTrust.recognised(nil),
    .recognised(STTConfidence(value: 0.5, source: .model)),
    .recognised(STTConfidence(value: 0.99, source: .heuristic)),
  ])
  func recognitionDoubtWaitsForATapInEverySetting(recognition: RecognitionTrust) {
    for behaviour in behaviours {
      let decision = gate.decide(
        turn(recognition: recognition), verdict: .faithful, settings: settings(behaviour))
      #expect(decision == .choose(reasons: [.recognitionNotTrusted], then: nil))
    }
  }

  @Test func nothingIsSpokenByItselfInChooseOrForSomeoneWhoSpeaks() {
    for behaviour in behaviours {
      for verdict in verdicts {
        let choose = gate.decide(turn(.choose), verdict: verdict, settings: settings(behaviour))
        let own = gate.decide(
          turn(), verdict: verdict, settings: settings(behaviour, style: .iSayIt))
        for decision in [choose, own] {
          guard case .choose(_, then: nil) = decision else {
            Issue.record("spoke: \(decision)")
            continue
          }
        }
      }
    }
  }

  @Test func liveNeedsTheUsersVerifiedVoice() {
    for speaker in [SpeakerCheck.unverified, .openedByTouch] {
      let decision = gate.decide(
        turn(.live, speaker: speaker), verdict: .faithful, settings: settings(.speakOwnWords))
      #expect(decision == .choose(reasons: [.speakerNotVerified], then: nil))
    }
    let verified = gate.decide(
      turn(.live, speaker: .verifiedUser), verdict: .faithful, settings: settings())
    #expect(verified == .speakRewrite(after: 0))
  }

  @Test func otherPreconditionsStopSpeech() {
    var cases: [(AutoSpeakTurn, AutoSpeakBlock)] = []
    var value = turn()
    value.isRepeatOfLastSpoken = true
    cases.append((value, .repeatOfLastSpoken))
    value = turn()
    value.isAppSpeechPlaying = true
    cases.append((value, .appSpeechPlaying))
    value = turn()
    value.isIndicatorVisible = false
    cases.append((value, .indicatorNotVisible))
    value = turn()
    value.isAssistiveTechnologyRunning = true
    cases.append((value, .assistiveTechnologyRunning))
    for (input, reason) in cases {
      let decision = gate.decide(input, verdict: .faithful, settings: settings(.speakOwnWords))
      #expect(decision == .choose(reasons: [reason], then: nil))
    }
    let unconfirmed = gate.decide(
      turn(), verdict: .faithful,
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks))
    #expect(unconfirmed == .choose(reasons: [.modeNotConfirmed], then: nil))
  }

  @Test func noRewriteNeverBecomesARewrite() {
    let decision = gate.decide(
      turn(rewrite: nil), verdict: .faithful,
      settings: settings(.showChoicesThenSpeak(after: 99)))
    #expect(
      decision
        == .choose(reasons: [.noRewrite], then: TimedSpeech(choice: .ownWords, delay: 15)))
  }
}

@Suite("Conversation settings")
struct ConversationSettingsTests {
  @Test func answeringStyleIsAskedOnceAndSurvivesARoundTrip() throws {
    var value = ConversationSettings()
    #expect(value.needsAnsweringStyleQuestion)
    value.answeringStyle = .iSayIt
    value.quickUnsure = .showChoicesThenSpeak(after: 7)
    let data = try JSONEncoder().encode(value)
    #expect(try JSONDecoder().decode(ConversationSettings.self, from: data) == value)
    #expect(value.primaryReplyAction == .showLarge)
    value.cannotTalkNow = true
    #expect(value.primaryReplyAction == .speak)
    #expect(value.answeringStyle == .iSayIt)
  }

  @Test func missingAndUnreadableKeysFallBackOneByOne() throws {
    let data = Data(#"{"answeringStyle":"i-say-it","mode":"nonsense"}"#.utf8)
    let value = try JSONDecoder().decode(ConversationSettings.self, from: data)
    #expect(value.answeringStyle == .iSayIt)
    #expect(value.mode == .choose)
    #expect(value.quickDelay == 3)
    #expect(value.talkView == .full)
  }

  @Test(arguments: TalkView.allCases)
  func talkViewSurvivesARoundTrip(view: TalkView) throws {
    let data = try JSONEncoder().encode(ConversationSettings(talkView: view))
    #expect(try JSONDecoder().decode(ConversationSettings.self, from: data).talkView == view)
  }

  @Test func delaysAreLimited() {
    #expect(ConversationSettings(quickDelay: 60).delay(for: .quick) == 5)
    #expect(ConversationSettings(quickDelay: .nan).delay(for: .quick) == 3)
    #expect(ConversationSettings(liveDelay: -1).delay(for: .live) == 0)
  }
}
