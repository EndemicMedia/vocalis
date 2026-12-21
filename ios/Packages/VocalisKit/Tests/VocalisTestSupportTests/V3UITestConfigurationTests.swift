import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private func expectV3TTSError<T>(
  _ expected: TTSError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as TTSError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

@Suite("V3 UI test TTS launch configuration (V3-T11)")
struct V3UITestConfigurationTests {
  @Test func keysMatchPinnedUITestEnvironmentLiterals() {
    #expect(UITestTTSConfiguration.voicesKey == "VOCALIS_UITEST_TTS_VOICES")
    #expect(UITestTTSConfiguration.speechDurationKey == "VOCALIS_UITEST_TTS_SPEECH_MS")
    #expect(UITestTTSConfiguration.speakFailureKey == "VOCALIS_UITEST_TTS_SPEAK_FAILURE")
    #expect(UITestTTSConfiguration.replayFailureKey == "VOCALIS_UITEST_TTS_REPLAY_FAILURE")
    #expect(
      UITestTTSConfiguration.VoiceFixture.allCases.map(\.rawValue) == [
        "all", "englishOnly", "portugueseOnly", "empty",
      ])
  }

  @Test func noEnvironmentKeepsFakeDefaults() async {
    let configuration = UITestTTSConfiguration(environment: [:])

    #expect(configuration.voiceFixture == .all)
    #expect(configuration.voices == TTSFixtures.allVoices)
    #expect(configuration.speechMilliseconds == 0)
    #expect(configuration.speechDuration == .zero)
    #expect(configuration.speakFailure == nil)
    #expect(configuration.replayFailure == nil)

    let catalog = configuration.makeVoiceCatalog()
    #expect(await catalog.availableVoices() == TTSFixtures.allVoices)
    let service = await configuration.makeTTSService()
    #expect(await service.speechDuration == .zero)
    #expect(await service.pendingSpeakResponseCount == 0)
    #expect(await service.pendingReplayResponseCount == 0)
    try? await service.speak(TTSFixtures.englishUtterance)
    #expect(await service.speakingState == .idle)
  }

  @Test func voiceFixtureSelectionMapsToTTSTFixtures() async {
    let cases: [(String, UITestTTSConfiguration.VoiceFixture, [TTSVoice])] = [
      ("all", .all, TTSFixtures.allVoices),
      ("englishOnly", .englishOnly, TTSFixtures.englishOnlyVoices),
      ("portugueseOnly", .portugueseOnly, TTSFixtures.portugueseOnlyVoices),
      ("empty", .empty, TTSFixtures.emptyVoices),
      ("  englishOnly \n", .englishOnly, TTSFixtures.englishOnlyVoices),
      ("unknown", .all, TTSFixtures.allVoices),
      ("", .all, TTSFixtures.allVoices),
    ]
    for (raw, fixture, voices) in cases {
      let configuration = UITestTTSConfiguration(environment: [
        UITestTTSConfiguration.voicesKey: raw
      ])
      #expect(configuration.voiceFixture == fixture, "raw: \(raw)")
      #expect(configuration.voices == voices, "raw: \(raw)")
      #expect(
        await configuration.makeVoiceCatalog().availableVoices() == voices,
        "raw: \(raw)")
    }

    let emptyCatalog = UITestTTSConfiguration(
      environment: [UITestTTSConfiguration.voicesKey: "empty"]
    ).makeVoiceCatalog()
    #expect(
      await emptyCatalog.availability(for: .english)
        == .unavailable(language: .english, fallback: nil))
  }

  @Test func speechDurationParsesNonNegativeMillisecondsAndFallsBackToZero() {
    let cases: [(String, Int)] = [
      ("0", 0),
      ("1", 1),
      ("1200", 1200),
      (" 250 ", 250),
      ("-5", 0),
      ("abc", 0),
      ("1.5", 0),
      ("", 0),
    ]
    for (raw, expected) in cases {
      let configuration = UITestTTSConfiguration(environment: [
        UITestTTSConfiguration.speechDurationKey: raw
      ])
      #expect(configuration.speechMilliseconds == expected, "raw: \(raw)")
      #expect(configuration.speechDuration == .milliseconds(Int64(expected)), "raw: \(raw)")
    }
    let missing = UITestTTSConfiguration(environment: [:])
    #expect(missing.speechMilliseconds == 0)
    #expect(missing.speechDuration == .zero)
  }

  @Test func makeTTSServiceQueuesOneShotSpeakFailure() async {
    let configuration = UITestTTSConfiguration(environment: [
      UITestTTSConfiguration.speakFailureKey: TTSError.synthesisFailed.code
    ])
    let service = await configuration.makeTTSService()
    #expect(await service.pendingSpeakResponseCount == 1)

    await expectV3TTSError(.synthesisFailed) {
      try await service.speak(TTSFixtures.englishUtterance)
    }
    #expect(await service.speakingState == .failed(.synthesisFailed))

    try? await service.speak(TTSFixtures.englishUtterance)
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingSpeakResponseCount == 0)
  }

  @Test func makeTTSServiceQueuesOneShotReplayFailure() async {
    let configuration = UITestTTSConfiguration(environment: [
      UITestTTSConfiguration.replayFailureKey: TTSError.audioUnavailable.code
    ])
    let service = await configuration.makeTTSService()
    #expect(await service.pendingReplayResponseCount == 1)
    try? await service.speak(TTSFixtures.portugueseUtterance)

    await expectV3TTSError(.audioUnavailable) {
      try await service.replay()
    }
    #expect(await service.speakingState == .failed(.audioUnavailable))

    try? await service.replay()
    #expect(await service.speakingState == .idle)
    #expect(await service.pendingReplayResponseCount == 0)
  }

  @Test func failureKeysMapEveryFrozenTTSErrorCodeAndIgnoreUnknownValues() {
    let codes: [(String, TTSError)] = [
      ("empty-text", .emptyText),
      ("text-too-long", .textTooLong(limit: ContentLimits.maximumTextLength)),
      ("invalid-rate", .invalidRate),
      ("invalid-pitch", .invalidPitch),
      ("nothing-to-replay", .nothingToReplay),
      ("voice-unavailable", .voiceUnavailable),
      ("synthesis-failed", .synthesisFailed),
      ("audio-unavailable", .audioUnavailable),
    ]
    for (raw, expected) in codes {
      let configuration = UITestTTSConfiguration(environment: [
        UITestTTSConfiguration.speakFailureKey: raw,
        UITestTTSConfiguration.replayFailureKey: " \(raw) ",
      ])
      #expect(configuration.speakFailure == expected, "speak raw: \(raw)")
      #expect(configuration.replayFailure == expected, "replay raw: \(raw)")
    }

    let invalid = UITestTTSConfiguration(environment: [
      UITestTTSConfiguration.speakFailureKey: "not-an-error",
      UITestTTSConfiguration.replayFailureKey: "",
    ])
    #expect(invalid.speakFailure == nil)
    #expect(invalid.replayFailure == nil)
  }

  @Test func configuredHarnessReportsScriptedSpeakFailureThenRetries() async {
    let configuration = UITestTTSConfiguration(environment: [
      UITestTTSConfiguration.voicesKey: "englishOnly",
      UITestTTSConfiguration.speakFailureKey: "synthesis-failed",
    ])
    let service = await configuration.makeTTSService()
    let recorder = FakeHistoryRecording()
    let harness = V3TTSFlowHarness(
      ttsService: service,
      voiceCatalog: configuration.makeVoiceCatalog(),
      historyRecording: recorder
    )

    let failed = await harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese
    )
    #expect(failed == .failed(.synthesisFailed))
    #expect(await harness.displayedText == TTSFixtures.portuguesePhrase)
    #expect(await harness.canReplay)
    #expect(await recorder.calls.count == 1)

    // English-only catalog falls back for pt-BR: the utterance uses the
    // English premium voice while keeping the pt-BR text and language.
    let utterance = await service.lastUtterance
    #expect(utterance?.voice == TTSFixtures.englishPremium)
    #expect(utterance?.language == .brazilianPortuguese)
    #expect(utterance?.text == TTSFixtures.portuguesePhrase)

    let retried = await harness.retry()
    #expect(retried == .completed)
    #expect(await harness.speakingState == .idle)
    #expect(await recorder.calls.count == 1)
  }

  /// `VocalisUITests` links no package product, so `V3UITestSupport` pins the
  /// launch keys, voice fixtures, error codes and output-card identifiers as
  /// literals. This keeps the two copies from drifting silently.
  @Test func uiTestSupportPinsMatchPackageConfiguration() throws {
    let repositoryRoot = URL(filePath: #filePath)
      .deletingLastPathComponent()  // VocalisTestSupportTests
      .deletingLastPathComponent()  // Tests
      .deletingLastPathComponent()  // VocalisKit
      .deletingLastPathComponent()  // Packages
      .deletingLastPathComponent()  // ios
      .deletingLastPathComponent()  // repo root
    let supportURL = repositoryRoot.appending(path: "ios/VocalisUITests/V3UITestSupport.swift")
    let source = try String(contentsOf: supportURL, encoding: .utf8)

    for key in [
      UITestTTSConfiguration.voicesKey,
      UITestTTSConfiguration.speechDurationKey,
      UITestTTSConfiguration.speakFailureKey,
      UITestTTSConfiguration.replayFailureKey,
    ] {
      #expect(source.contains("\"\(key)\""), "missing launch key \(key)")
    }
    for fixture in UITestTTSConfiguration.VoiceFixture.allCases {
      #expect(
        source.contains("case \(fixture.rawValue)"),
        "missing voice fixture \(fixture.rawValue)")
    }
    for error in [
      TTSError.emptyText, .textTooLong(limit: ContentLimits.maximumTextLength), .invalidRate,
      .invalidPitch, .nothingToReplay, .voiceUnavailable, .synthesisFailed, .audioUnavailable,
    ] {
      #expect(source.contains("\"\(error.code)\""), "missing error code \(error.code)")
    }
    for identifier in [
      "output-card", "output-status", "output-text", "output-error", "output-stop",
      "output-replay",
    ] {
      #expect(source.contains("\"\(identifier)\""), "missing output identifier \(identifier)")
    }

    // E2E-03 family pins (V3-T12): the phrase row prefix, the deterministic
    // history entry ID prefix and the V3 history row action suffixes.
    #expect(source.contains("phrases-row-"), "missing phrase row identifier prefix")
    let historyPrefix = String(LocalDataFixtures.historyID(1).uuidString.prefix(24))
    #expect(
      source.contains("\"\(historyPrefix)\""),
      "history entry ID prefix drifted from LocalDataFixtures.historyID")
    for action in ["speak", "save-phrase", "delete"] {
      #expect(source.contains("\"\(action)\""), "missing history row action \(action)")
    }
  }
}
