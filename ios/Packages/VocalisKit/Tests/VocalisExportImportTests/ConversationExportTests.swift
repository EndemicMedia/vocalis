import Foundation
import Testing
import VocalisContracts
import VocalisExportImport
import VocalisTestSupport

#if canImport(PDFKit) && canImport(UIKit)
  import PDFKit
#endif

@Suite("Conversation export")
struct ConversationExportTests {
  private let utc = TimeZone(secondsFromGMT: 0)!
  private let start = Date(timeIntervalSince1970: 1_798_034_400)  // 2026-12-23 14:00 UTC

  private func entry(
    _ text: String, at offset: TimeInterval, input: String? = nil,
    heard: String? = nil, speaker: UtteranceSpeaker = .appVoice, index: UInt64 = 1
  ) -> HistoryEntry {
    HistoryEntry(
      id: LocalDataFixtures.historyID(index), text: text, language: .english, source: .text,
      createdAt: start.addingTimeInterval(offset), inputText: input,
      speaker: speaker, heardText: heard)
  }

  private var conversation: Conversation {
    Conversation(
      title: "Landlord", partnerLabel: "Sam", startedAt: start,
      summary: ConversationSummary(
        topic: "The heating", agreed: ["A visit on Friday"], openQuestions: ["Who pays?"]))
  }

  private func markdown(
    _ entries: [HistoryEntry], options: ConversationExportOptions = ConversationExportOptions(),
    strings: ConversationExportStrings = .english
  ) -> String {
    ConversationExport.markdown(
      ConversationExport.document(
        conversation: conversation, entries: entries, options: options, strings: strings,
        timeZone: utc))
  }

  @Test func englishFileMatchesTheExpectedText() {
    let result = markdown([
      entry("Can you come Friday?", at: 120, heard: "come fry day", speaker: .appVoice, index: 2),
      entry("Hello.", at: 0, index: 1),
    ])
    #expect(
      result == """
        # Landlord

        _2026-12-23_

        ## What you said

        _Other people's words are not kept._

        - **14:00** Hello.
        - **14:02** Can you come Friday?\\
          My words: come fry day

        """)
  }

  @Test func summaryIsAbsentUnlessTurnedOnAndPartnerNameIsNeverWritten() {
    let entries = [entry("Hello.", at: 0)]
    let without = markdown(entries)
    #expect(!without.contains("Summary"))
    #expect(!without.contains("heating"))
    #expect(!without.contains("Sam"))

    let with = markdown(entries, options: ConversationExportOptions(includesSummary: true))
    #expect(with.contains("## Summary\n\n_Made by Vocalis on this iPad. It may be wrong._"))
    #expect(with.contains("### What it was about\n\nThe heating"))
    #expect(with.contains("### What was agreed\n\n- A visit on Friday"))
    #expect(with.contains("### Still open\n\n- Who pays?"))
    #expect(!with.contains("What you said you would do"))
    #expect(!with.contains("Sam"))
  }

  @Test func ownWordsAndTimesCanBeLeftOut() {
    let result = markdown(
      [entry("Yes please.", at: 0, input: "yes pls")],
      options: ConversationExportOptions(includesOwnWords: false, includesTimes: false))
    #expect(result.contains("- Yes please.\n"))
    #expect(!result.contains("yes pls"))
    #expect(!result.contains("14:00"))
  }

  @Test func sameWordsAreNotRepeatedAndOwnVoiceIsLabelled() {
    let result = markdown([entry("Hi", at: 0, heard: "Hi", speaker: .ownVoice)])
    #expect(!result.contains("My words"))
    #expect(result.contains("(said in your own voice)"))
  }

  @Test func markdownInTheUsersTextIsEscapedAndLineBreaksAndEmojiSurvive() {
    let result = markdown([entry("# *not* a_heading [x](y) <b> 😀\n\n- item\n2. two", at: 0)])
    #expect(
      result.contains(
        "- **14:00** \\# \\*not\\* a\\_heading \\[x\\](y) \\<b\\> 😀\\\n  \\\n  \\- item\\\n  2\\. two\n"
      ))
  }

  @Test func portugueseFileUsesPortugueseWordsAndKeepsAccents() {
    let strings = ConversationExportStrings.strings(for: .brazilianPortuguese)
    let result = markdown(
      [entry("Você pode repetir?", at: 0, input: "repete")], strings: strings)
    #expect(result.contains("## O que você disse"))
    #expect(result.contains("Minhas palavras: repete"))
    #expect(result.contains("Você pode repetir?"))
  }

  @Test func singlePhrasesHaveTheirOwnTitleAndFileNameHasNoTitle() {
    let document = ConversationExport.document(
      conversation: nil, entries: [entry("Water, please.", at: 0)],
      isSinglePhrases: true, timeZone: utc)
    #expect(document.blocks.first == .title("Single phrases"))
    #expect(
      ConversationExport.fileName(date: start, fileExtension: "pdf", timeZone: utc)
        == "Vocalis conversation 2026-12-23.pdf")
  }

  #if canImport(PDFKit) && canImport(UIKit)
    @Test func pdfHoldsSelectableTextAcrossPagesAndNoSummaryByDefault() throws {
      let entries = (1...80).map {
        entry("Sentence number \($0) 😀", at: TimeInterval($0), index: UInt64($0))
      }
      let data = ConversationPDFRenderer.data(
        for: ConversationExport.document(
          conversation: conversation, entries: entries, timeZone: utc))
      let pdf = try #require(PDFDocument(data: data))
      #expect(pdf.pageCount > 1)
      let text = try #require(pdf.string)
      #expect(text.contains("Sentence number 1 "))
      #expect(text.contains("Sentence number 80"))
      #expect(!text.contains("heating"))
    }
  #endif
}
