import Foundation
import Testing
import VocalisAI
import VocalisContracts
import VocalisTestSupport

@Suite("Expansion candidate parser")
struct ExpansionCandidateParserTests {
  private let parser = ExpansionCandidateParser()

  @Test func validOutputIsDecodedInModelOrder() throws {
    let raw = """
      {"candidates":[{"text":"I need water, please.","tone":"polite"},\
      {"text":"Could I have water?","tone":"question"}],\
      "caveat":"Tap water assumed."}
      """
    let result = try parser.parse(raw, maxCandidates: 3)
    #expect(result.candidates.map(\.text) == ["I need water, please.", "Could I have water?"])
    #expect(result.candidates.map(\.tone) == ["polite", "question"])
    #expect(result.caveat == "Tap water assumed.")
    #expect(!result.isPartial)
    #expect(!result.isEmpty)
  }

  @Test func validOutputWithoutCaveatHasNilCaveat() throws {
    let raw = #"{"candidates":[{"text":"I need water.","tone":"neutral"}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.count == 1)
    #expect(result.caveat == nil)
  }

  @Test func proseIsRejected() throws {
    let scenario = try #require(ExpansionFixtures.llmScenario(id: "malformed-prose"))
    #expect(throws: ExpansionError.malformedOutput) {
      try parser.parse(scenario.tokens.joined(), maxCandidates: 2)
    }
  }

  @Test func truncatedJSONSalvagesTheCompleteStringElement() throws {
    let scenario = try #require(ExpansionFixtures.llmScenario(id: "malformed-truncated-json"))
    let result = try parser.parse(scenario.tokens.joined(), maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["I need water"])
    #expect(result.candidates[0].tone == ExpansionCandidateParser.fallbackTone)
    #expect(result.isPartial)
  }

  @Test func partialMixedFixtureSalvagesOneCandidate() throws {
    let scenario = try #require(ExpansionFixtures.llmScenario(id: "partial-mixed"))
    let result = try parser.parse(scenario.tokens.joined(), maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["I need a taxi, please."])
    #expect(result.isPartial)
  }

  @Test func truncatedJSONWithNoCompleteElementIsRejected() {
    #expect(throws: ExpansionError.malformedOutput) {
      try parser.parse(#"{"candidates": [{"text": "I need"#, maxCandidates: 2)
    }
  }

  @Test func blankOutputIsRejected() {
    for raw in ["", "   ", "\n\t "] {
      #expect(throws: ExpansionError.noCandidates) {
        try parser.parse(raw, maxCandidates: 2)
      }
    }
  }

  @Test func emptyCandidateArrayIsRejected() {
    #expect(throws: ExpansionError.noCandidates) {
      try parser.parse(#"{"candidates":[]}"#, maxCandidates: 2)
    }
  }

  @Test func allInvalidEntriesAreMalformed() {
    let raw = #"{"candidates":[{"text":"   ","tone":"a"},{"text":"","tone":"b"}]}"#
    #expect(throws: ExpansionError.malformedOutput) {
      try parser.parse(raw, maxCandidates: 2)
    }
  }

  @Test func textAtTheLimitIsKeptAndOneOverIsDropped() throws {
    let atLimit = String(repeating: "a", count: ContentLimits.maximumTextLength)
    let overLimit = String(repeating: "b", count: ContentLimits.maximumTextLength + 1)
    let raw = """
      {"candidates":[{"text":"\(atLimit)","tone":"t"},\
      {"text":"\(overLimit)","tone":"t"},\
      {"text":"short","tone":"t"}]}
      """
    let result = try parser.parse(raw, maxCandidates: 3)
    #expect(result.candidates.map(\.text) == [atLimit, "short"])
    #expect(result.isPartial)
  }

  @Test func whitespaceAndControlCharactersAreCollapsed() throws {
    let raw = #"{"candidates":[{"text":"  I\nneed\twater  ","tone":" calm "}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates[0].text == "I need water")
    #expect(result.candidates[0].tone == "calm")
  }

  @Test func blankToneBecomesTheFallbackTone() throws {
    let raw = #"{"candidates":[{"text":"I need water.","tone":"  "}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates[0].tone == "neutral")
  }

  @Test func overlongToneIsTruncatedToTheLimit() throws {
    let tone = String(repeating: "t", count: ExpansionOutputContract.maximumToneCharacters + 5)
    let raw = #"{"candidates":[{"text":"I need water.","tone":"\#(tone)"}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates[0].tone.count == ExpansionOutputContract.maximumToneCharacters)
  }

  @Test func caveatLimitsAreEnforced() throws {
    let atLimit = String(repeating: "c", count: ExpansionOutputContract.maximumCaveatCharacters)
    let overLimit = atLimit + "c"
    let rawAt = #"{"candidates":[{"text":"a","tone":"t"}],"caveat":"\#(atLimit)"}"#
    let rawOver = #"{"candidates":[{"text":"a","tone":"t"}],"caveat":"\#(overLimit)"}"#
    #expect(try parser.parse(rawAt, maxCandidates: 1).caveat == atLimit)
    #expect(try parser.parse(rawOver, maxCandidates: 1).caveat == nil)
  }

  @Test func duplicateTextsAreRemovedCaseInsensitively() throws {
    let raw = """
      {"candidates":[{"text":"I need water.","tone":"a"},\
      {"text":"i need water.","tone":"b"},\
      {"text":"Where is the station?","tone":"c"}]}
      """
    let result = try parser.parse(raw, maxCandidates: 3)
    #expect(result.candidates.map(\.text) == ["I need water.", "Where is the station?"])
    #expect(!result.isPartial)
  }

  @Test func candidateCountIsCappedAtTheRequestMaximum() throws {
    let entries = (1...5).map { #"{"text":"candidate \#($0)","tone":"t"}"# }
    let raw = #"{"candidates":[\#(entries.joined(separator: ","))]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["candidate 1", "candidate 2"])
  }

  @Test func invalidCandidateCountIsRejected() {
    for maximum in [0, ExpansionRequest.maximumCandidates + 1] {
      #expect(throws: ExpansionError.invalidConfiguration) {
        try parser.parse(#"{"candidates":[{"text":"a","tone":"t"}]}"#, maxCandidates: maximum)
      }
    }
  }

  @Test func fencedJSONIsSalvagedAsPartial() throws {
    let raw = """
      ```json
      {"candidates":[{"text":"I need water.","tone":"t"}],"caveat":"maybe"}
      ```
      """
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["I need water."])
    #expect(result.caveat == "maybe")
    #expect(result.isPartial)
  }

  @Test func missingToneSkipsOnlyThatEntry() throws {
    let raw = #"{"candidates":[{"text":"no tone"},{"text":"ok","tone":"t"}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["ok"])
    #expect(result.isPartial)
  }

  @Test func bareStringEntriesAreSalvagedAsPartial() throws {
    let raw = #"{"candidates":["only a string"]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["only a string"])
    #expect(result.isPartial)
  }

  @Test func bracesInsideTextDoNotEndTheObjectEarly() throws {
    let raw = #"{"candidates":[{"text":"Use {braces} now","tone":"t"},{"text":"trunc"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates.map(\.text) == ["Use {braces} now"])
    #expect(result.isPartial)
  }

  @Test func escapedQuotesAndUnicodeAreDecoded() throws {
    let raw = #"{"candidates":[{"text":"She said \"hi\" to café 😀","tone":"t"}]}"#
    let result = try parser.parse(raw, maxCandidates: 2)
    #expect(result.candidates[0].text == "She said \"hi\" to café 😀")
  }

  @Test func parsingIsDeterministicAcrossRetries() throws {
    let request = ExpansionRequest(
      fragment: "I need water",
      language: .english,
      maxCandidates: 2
    )
    let firstRaw = #"{"candidates":[{"text":"I need water.","tone":"a"}]}"#
    let secondRaw = #"{"candidates":[{"text":"Could I have water?","tone":"b"}]}"#
    let first = try parser.parse(firstRaw, maxCandidates: request.maxCandidates)
    let retry = try parser.parse(secondRaw, maxCandidates: request.maxCandidates)
    #expect(first != retry)
    #expect(try parser.parse(firstRaw, maxCandidates: request.maxCandidates) == first)
    #expect(request.fragment == "I need water")
  }
}
