import Foundation
import Testing
import VocalisContracts

@testable import VocalisAI

/// Scripted stand-in for the platform model.
private struct ScriptedGenerator: OnDeviceTextGenerating {
  var state = OnDeviceModelAvailability.available
  var unsupported: Set<LanguageTag> = []
  var answer: @Sendable (OnDeviceTextRequest) async throws -> String

  func availability(for language: LanguageTag?) -> OnDeviceModelAvailability {
    if let language, unsupported.contains(language) {
      return .unavailable(.unsupportedLanguage)
    }
    return state
  }

  func generate(_ request: OnDeviceTextRequest) async throws -> String {
    try await answer(request)
  }

  static func says(_ text: String) -> ScriptedGenerator {
    ScriptedGenerator { _ in text }
  }

  static func fails(_ error: OnDeviceTextError) -> ScriptedGenerator {
    ScriptedGenerator { _ in throw error }
  }

  static let hangs = ScriptedGenerator { _ in
    try await Task.sleep(for: .seconds(60))
    return ""
  }
}

private let talk = [
  "We could not finish the report on Friday.",
  "Can you send it to me by Monday?",
]

@Suite("On-device rephrasing")
struct OnDeviceExpansionTests {
  private let request = ExpansionRequest(fragment: "need water please", language: .english)

  private func error(of generator: ScriptedGenerator, _ request: ExpansionRequest) async
    -> ExpansionError?
  {
    do {
      _ = try await OnDeviceExpansionService(generator: generator).expand(request)
      return nil
    } catch {
      return error
    }
  }

  @Test func candidatesPassThroughTheGuardrails() async throws {
    let output = """
      {"candidates":[{"text":"I need some water, please.","tone":"neutral"},\
      {"text":"I promise I will call the doctor tomorrow at 5.","tone":"neutral"}]}
      """
    let result = try await OnDeviceExpansionService(generator: ScriptedGenerator.says(output))
      .expand(request)
    #expect(result.candidates.map(\.text) == ["I need some water, please."])
    #expect(result.modelMetadata == OnDeviceLLMService.metadata)
  }

  @Test func unavailableModelIsReported() async {
    let generator = ScriptedGenerator(state: .unavailable(.appleIntelligenceOff)) { _ in "" }
    #expect(await error(of: generator, request) == .modelUnavailable)
  }

  @Test func unsupportedLanguageIsReported() async {
    let generator = ScriptedGenerator(unsupported: [.english]) { _ in "" }
    #expect(await error(of: generator, request) == .modelUnavailable)
  }

  @Test func systemTooOldIsReported() async {
    let service = OnDeviceAssistant(generator: UnavailableTextGenerator())
    await #expect(throws: ExpansionError.modelUnavailable) {
      _ = try await service.expansion.expand(request)
    }
    #expect(
      await service.reader.availability(for: .english) == .unavailable(.systemTooOld))
  }

  @Test func refusalMeansNoCandidates() async {
    #expect(await error(of: .fails(.refused), request) == .noCandidates)
  }

  @Test func refusalInProseIsNeverOffered() async {
    let generator = ScriptedGenerator.says("Sorry, I cannot help with that.")
    #expect(await error(of: generator, request) == .malformedOutput)
  }

  @Test func slowModelTimesOut() async {
    let service = OnDeviceExpansionService(
      generator: ScriptedGenerator.hangs,
      configuration: .init(generationConfig: LLMGenerationConfig(timeout: .milliseconds(50))))
    await #expect(throws: ExpansionError.timedOut) {
      _ = try await service.expand(request)
    }
  }

  @Test func cancelEndsTheCall() async throws {
    let service = OnDeviceExpansionService(generator: ScriptedGenerator.hangs)
    let call = Task { [request] in try await service.expand(request) }
    try await Task.sleep(for: .milliseconds(50))
    await service.cancel()
    await #expect(throws: ExpansionError.cancelled) { _ = try await call.value }
  }
}

@Suite("On-device reading")
struct OnDeviceReadingTests {
  private func read(_ generator: ScriptedGenerator, _ lines: [String] = talk) async
    -> ConversationReading
  {
    await OnDeviceConversationReader(generator: generator).read(lines: lines, language: .english)
  }

  @Test func closedVocabularyAndPointersAreRead() async {
    let output = """
      ```json
      {"tone":"Negative","style":"formal","toneLine":1,"askedLine":2}
      ```
      """
    #expect(
      await read(.says(output))
        == ConversationReading(tone: .negative, style: .formal, askedIndex: 1, toneLineIndex: 0))
  }

  @Test func unknownWordsAndLinesAreDropped() async {
    let output = #"{"tone":"furious","style":"rude","toneLine":1,"askedLine":9}"#
    #expect(await read(.says(output)) == .unclear)
  }

  @Test func pointersSurviveTheWindow() async {
    let lines = (0..<20).map { "this is line number \($0)" }
    let reading = await read(.says(#"{"tone":"neutral","askedLine":1}"#), lines)
    #expect(reading.askedIndex == 8)
  }

  @Test func refusalFailureAndProseAreUnclear() async {
    #expect(await read(.fails(.refused)) == .unclear)
    #expect(await read(.fails(.failed)) == .unclear)
    #expect(await read(.says("I can't help with that.")) == .unclear)
  }

  @Test func tooFewWordsAskNoModel() async {
    let generator = ScriptedGenerator { _ in
      Issue.record("the model was asked")
      return ""
    }
    #expect(await read(generator, ["Hello there"]).hasEnoughWords == false)
  }

  @Test func impressionIsClosed() async {
    let reader = OnDeviceConversationReader(
      generator: ScriptedGenerator.says(#"{"sounds":"may-sound-sharp"}"#))
    #expect(
      await reader.impression(of: "No.", after: talk, language: .english) == .maySoundSharp)
    let other = OnDeviceConversationReader(
      generator: ScriptedGenerator.says(#"{"sounds":"wrong"}"#))
    #expect(await other.impression(of: "No.", after: talk, language: .english) == nil)
  }

  @Test func summaryNeedsTheJSONShape() async {
    let good = OnDeviceConversationReader(
      generator: ScriptedGenerator.says(#"{"summary":"A report is due."}"#))
    #expect(
      await good.summarize(newLines: talk, previous: nil, language: .english)
        == "A report is due.")
    let prose = OnDeviceConversationReader(
      generator: ScriptedGenerator.says("Sorry, I cannot summarise that."))
    #expect(await prose.summarize(newLines: talk, previous: nil, language: .english) == nil)
  }

  @Test func promptsHoldNoVerdictWords() {
    let prompts = [
      OnDevicePrompts.readingInstructions, OnDevicePrompts.impressionInstructions,
      OnDevicePrompts.summaryInstructions,
    ].joined().lowercased()
    for word in ["inappropriate", "wrong", "rude", "should have", "autis", "disorder"] {
      #expect(!prompts.contains(word))
    }
  }
}
