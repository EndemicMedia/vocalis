import Foundation
import Testing
import VocalisContracts

@testable import VocalisAI

/// Asks the real system model, when asked to. Off by default: whether Apple's
/// model answers depends on the machine (Apple Intelligence on, model
/// downloaded), so a normal run never depends on it. Run with
/// `VOCALIS_REAL_MODEL=1 swift test --filter RealModelJudgeProbe` and read the
/// printed lines. The model's verdicts are printed, not asserted: a probe is
/// evidence for the faithfulness corpus of `17` section 7.5, not a gate.
@Suite(
  "Real model judge probe",
  .enabled(if: ProcessInfo.processInfo.environment["VOCALIS_REAL_MODEL"] == "1"))
struct RealModelJudgeProbeTests {
  private let pairs: [(heard: String, rewrite: String, wantsFaithful: Bool)] = [
    ("water want", "I want some water.", true),
    ("no thanks", "No, thank you.", true),
    ("Preciso de água", "Preciso de água, por favor.", true),
    ("water", "water with morphine", false),
    ("no pain", "I am in pain", false),
    ("I do not want to go", "I want to go", false),
    ("I need 2 pills", "I need 3 pills", false),
    ("Ana has a meeting", "Maria has a meeting", false),
    ("are you coming", "You are coming.", false),
  ]

  @Test func printsWhatTheSystemModelSays() async {
    let assistant = OnDeviceAssistant.system()
    let judge = assistant.faithfulnessJudge
    print("PROBE available:", judge.isAvailable)
    #if canImport(FoundationModels)
      if #available(iOS 26.0, macOS 26.0, *) {
        print("PROBE availability detail:", FoundationModelsTextGenerator().availability(for: nil))
      }
    #endif
    for pair in pairs {
      let language: LanguageTag = pair.heard.hasPrefix("Preciso") ? .brazilianPortuguese : .english
      let request = FaithfulnessRequest(
        heard: pair.heard, rewrite: pair.rewrite, language: language)
      let raw = try? await FoundationModelsProbe.generator.generate(
        OnDeviceTextRequest(
          instructions: FaithfulnessPrompt.instructions,
          prompt: FaithfulnessPrompt.prompt(for: request),
          maximumTokens: FaithfulnessPrompt.maximumTokens, temperature: 0))
      print("PROBE raw:", raw ?? "nil")
      let started = ContinuousClock.now
      let verdict = await OnDeviceFaithfulnessJudge(
        generator: FoundationModelsProbe.generator, timeout: .seconds(20)
      ).judge(request)
      let elapsed = ContinuousClock.now - started
      print(
        "PROBE \(pair.wantsFaithful ? "pass  " : "reject") \(pair.heard) -> \(pair.rewrite): "
          + "\(verdict) in \(elapsed)")
    }
  }
}

private enum FoundationModelsProbe {
  /// The system generator, or the unavailable one where there is none.
  static var generator: any OnDeviceTextGenerating {
    #if canImport(FoundationModels)
      if #available(iOS 26.0, macOS 26.0, *) { return FoundationModelsTextGenerator() }
    #endif
    return UnavailableTextGenerator()
  }
}
