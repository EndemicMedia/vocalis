import SwiftUI
import Testing
import VocalisContracts

@testable import VocalisConversation
@testable import VocalisFeatures

/// `20` principle 13: the other person sees only what was said.
@MainActor
@Suite("Partner panel")
struct PartnerPanelTests {
  private static let strings = TalkStrings(localeIdentifier: "en")
  private static let committed = "COMMITTED"
  private static let aside = "ASIDE"
  private static let wordings = Wordings(
    ownWords: "DRAFT", rewrites: ["WORDING"], ruleIssues: [], recognition: .typed,
    speaker: .openedByTouch)

  private static let answers: [AnswerPhase] = [
    .idle, .capturing, .transcribing, .composing, .judging(wordings), .choosing(wordings),
    .countdown(
      wordings,
      Countdown(speech: TimedSpeech(choice: .rewrite, delay: 3))),
    .showingLarge(committed, wordings), .showingLarge(committed, nil), .speaking(committed),
    .said(committed), .nothingHeard,
  ]

  private static let fixedLines: Set<String> = [
    "This side is for you.", "I am listening.",
    "Give me a moment. I am choosing my words.", "Listening is paused.",
  ]

  @Test func everyStateShowsOnlyAFixedLineOrTheCommittedSentence() {
    for phase in ConversationPhase.allCases {
      for moment in AnswerMoment.allCases {
        for answer in Self.answers {
          for aside in [nil, Self.aside] {
            let sentence = aside ?? answer.committedSentence
            let text = PartnerPanelModel(phase: phase, moment: moment, committed: sentence)
              .text(Self.strings)
            let isAllowed = text.map { Self.fixedLines.contains($0) || $0 == sentence } ?? true
            #expect(isAllowed, "\(phase) \(moment) \(answer): \(text ?? "")")
          }
        }
      }
    }
  }

  @Test(arguments: [
    (ConversationPhase.none, AnswerMoment.listen, nil, PartnerPanelModel.forYou),
    (.none, .after, "Hi", .sentence("Hi")),
    (.setup, .listen, nil, .forYou),
    (.listening, .listen, nil, .listening),
    (.listening, .theyAsk, nil, .listening),
    (.listening, .hearing, nil, .choosing),
    (.listening, .composing, nil, .choosing),
    (.listening, .pick, nil, .choosing),
    (.listening, .nothingHeard, nil, .choosing),
    (.listening, .pick, "Hi", .sentence("Hi")),
    (.listening, .speaking, "Hi", .sentence("Hi")),
    (.listening, .after, "Hi", .sentence("Hi")),
    (.paused, .listen, nil, .paused),
    (.paused, .after, "Hi", .paused),
    (.paused, .speaking, "Hi", .sentence("Hi")),
    (.askingEnd, .listen, nil, .listening),
    (.message, .speaking, "Hi", .footerOnly),
    (.ended, .after, "Hi", .footerOnly),
  ])
  func showsTheRowOfTheTable(
    phase: ConversationPhase, moment: AnswerMoment, committed: String?,
    expected: PartnerPanelModel
  ) {
    #expect(PartnerPanelModel(phase: phase, moment: moment, committed: committed) == expected)
  }

  @Test(arguments: [ColorScheme.light, .dark], [400.0, 590.0])
  func rendersInHalfACanvas(scheme: ColorScheme, height: Double) throws {
    let long = String(repeating: "I would like a glass of water, please. ", count: 8)
    for model in [PartnerPanelModel.listening, .sentence(long), .footerOnly] {
      let renderer = ImageRenderer(
        content: PartnerPanel(model: model, strings: Self.strings)
          .frame(width: 800, height: height)
          .environment(\.colorScheme, scheme))
      let image = try #require(renderer.cgImage)
      #expect(image.height == Int(height))
    }
  }
}
