import Testing
import VocalisContracts
import VocalisConversation

@testable import VocalisFeatures

@Suite("Talk ready words")
struct TalkReadyWordsTests {
  static let languages = ["en", "pt-BR"]

  @Test(arguments: languages)
  func everyReadyGroupHasOneToSixSentences(language: String) {
    let strings = TalkStrings(localeIdentifier: language)
    for group in ReadyPhraseGroup.allCases where group != .favourites {
      let phrases = strings.readyPhrases(group)
      #expect((1...6).contains(phrases.count), "\(group)")
      #expect(Set(phrases.map(\.id)).count == phrases.count, "\(group)")
    }
  }

  @Test func slowingDownAlwaysOffersLeavingAndHelp() {
    let ids = TalkStrings(localeIdentifier: "en").readyPhrases(.slowItDown).map(\.id)
    #expect(ids.contains("leave"))
    #expect(ids.contains("help"))
  }

  @Test(arguments: languages)
  func tipsAndNotesCarryNoVerdict(language: String) {
    let strings = TalkStrings(localeIdentifier: language)
    let tips = TipKind.allCases.map { strings.tip($0) }
    let words =
      tips.flatMap { [$0.line, $0.action, $0.reason] }
      + ReplyImpression.allCases.map { strings.impression($0) }
    let verdicts = [
      "inappropriate", "wrong", "rude", "should have", "calm down", "inadequado", "errado",
      "grosseiro", "deveria",
    ]
    for word in words {
      #expect(!verdicts.contains { word.lowercased().contains($0) }, "\(word)")
    }
  }

  @Test func theNoteUsesTheClosedList() {
    let strings = TalkStrings(localeIdentifier: "en")
    #expect(
      ReplyImpression.allCases.map { strings.impression($0) } == [
        "Sounds clear and polite", "Sounds direct", "Sounds warm", "Sounds short",
        "May sound sharp",
      ])
  }
}
