import Testing
import VocalisContracts

@testable import VocalisConversation

@Suite("Tip policy")
struct TipPolicyTests {
  struct Row: Sendable {
    let situation: TipSituation
    let tip: TipKind?
  }

  static let rows = [
    Row(situation: TipSituation(moment: .listen), tip: nil),
    Row(situation: TipSituation(moment: .listen, tone: .negative), tip: .slowDown),
    Row(situation: TipSituation(moment: .theyAsk, tone: .mixed), tip: .askWhatTheyMean),
    Row(situation: TipSituation(moment: .theyAsk, questionsInARow: 2), tip: .askedTwice),
    Row(
      situation: TipSituation(moment: .theyAsk, tone: .negative, questionsInARow: 2),
      tip: .slowDown),
    Row(situation: TipSituation(moment: .hearing, tone: .negative), tip: nil),
    Row(situation: TipSituation(moment: .composing, tone: .negative), tip: nil),
    Row(situation: TipSituation(moment: .pick, tone: .negative), tip: nil),
    Row(situation: TipSituation(moment: .speaking, tone: .negative), tip: nil),
    Row(situation: TipSituation(moment: .listen, isSimple: true, tone: .negative), tip: nil),
    Row(situation: TipSituation(moment: .listen, isWriting: true, tone: .negative), tip: nil),
  ]

  @Test(arguments: rows)
  func decides(row: Row) {
    #expect(TipPolicy().tip(for: row.situation) == row.tip)
  }

  @Test func onlyEnabledKindsAreShown() {
    let policy = TipPolicy(enabled: [.askedTwice])
    #expect(policy.tip(for: TipSituation(moment: .listen, tone: .negative)) == nil)
  }

  @Test func notHelpfulLowersAKindThenMutesIt() {
    var policy = TipPolicy()
    let both = TipSituation(moment: .theyAsk, tone: .negative, questionsInARow: 2)
    let one = TipSituation(moment: .listen, tone: .negative)
    policy.markNotHelpful(.slowDown)
    #expect(policy.tip(for: both) == .askedTwice)
    #expect(policy.tip(for: one) == .slowDown)
    policy.markNotHelpful(.slowDown)
    #expect(policy.tip(for: one) == nil)
  }
}
