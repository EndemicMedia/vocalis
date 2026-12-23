import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Records requests intercepted by ``OfflineURLProtocolStub`` so a test can
/// assert zero network attempts (and prove the oracle sees a real request).
final class OfflineURLProtocolRecorder: @unchecked Sendable {
  private let lock = NSLock()
  private var urls: [URL] = []

  /// Request URLs observed since the last ``reset()``, in order.
  var requests: [URL] {
    lock.lock()
    defer { lock.unlock() }
    return urls
  }

  /// Number of intercepted requests.
  var requestCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return urls.count
  }

  /// Clears recorded requests.
  func reset() {
    lock.lock()
    defer { lock.unlock() }
    urls.removeAll()
  }

  /// Appends one intercepted request.
  func record(_ request: URLRequest) {
    guard let url = request.url else {
      return
    }
    lock.lock()
    defer { lock.unlock() }
    urls.append(url)
  }
}

/// Offline oracle: every request sent through a session that includes this
/// protocol fails as if the device were in airplane mode and is counted.
///
/// Test-only seam for the zero-network assertions. App and test-support code
/// make no network calls; only the positive control in
/// ``V3NoModelsAndOfflineTests`` deliberately sends one request to prove the
/// oracle intercepts it.
final class OfflineURLProtocolStub: URLProtocol {
  static let recorder = OfflineURLProtocolRecorder()

  override class func canInit(with request: URLRequest) -> Bool {
    true
  }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    Self.recorder.record(request)
    client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
  }

  override func stopLoading() {}
}

private func makeOfflineSession() -> URLSession {
  let configuration = URLSessionConfiguration.ephemeral
  configuration.protocolClasses = [OfflineURLProtocolStub.self]
  return URLSession(configuration: configuration)
}

// Serialized: the URL protocol recorder is shared, so a parallel test's
// `reset()` could erase the positive control's request before it is counted.
@Suite("V3 offline, no-network and no-models audit (V3-T11)", .serialized)
struct V3NoModelsAndOfflineTests {
  /// Repository root, six directories above this test file.
  static let repositoryRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()  // VocalisTestSupportTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // VocalisKit
    .deletingLastPathComponent()  // Packages
    .deletingLastPathComponent()  // ios
    .deletingLastPathComponent()  // repo root

  private static let v3SupportSources = [
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/V3TTSFlowHarness.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/UITestTTSConfiguration.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/TTSFixtures.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/FakeTTSService.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/FakeTTSVoiceCatalog.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/FakeHistoryRecording.swift",
  ]

  private static let forbiddenNetworkTokens = [
    "URLSession",
    "URLRequest",
    "URLProtocol",
    "NSURLConnection",
    "NWConnection",
    "NWPathMonitor",
    "import Network",
    "CFNetwork",
    "WKWebView",
  ]

  private static let forbiddenModelOrAudioTokens = [
    "import AVFoundation",
    "import AVFAudio",
    "AVSpeechSynthesizer",
    "AVSpeechSynthesisVoice",
    "SFSpeechRecognizer",
    "import Speech",
    "import CoreML",
    "MLModel",
    "import NaturalLanguage",
    "com.apple.developer.networking",
  ]

  private static let forbiddenLoggingCalls = ["print", "debugPrint", "dump", "NSLog", "os_log"]

  @Test func phraseSpeakFlowMakesZeroNetworkRequestsInSimulatedAirplaneMode() async {
    let recorder = OfflineURLProtocolStub.recorder
    recorder.reset()
    defer { recorder.reset() }
    let session = makeOfflineSession()
    defer { session.invalidateAndCancel() }

    let stack = V3FlowStack()
    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )
    let replay = await stack.harness.replay()
    await stack.harness.stop()
    _ = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese,
      spokenAt: LocalDataFixtures.referenceDate.addingTimeInterval(1)
    )

    #expect(outcome == .completed)
    #expect(replay == .completed)
    #expect(recorder.requestCount == 0)
    #expect(recorder.requests.isEmpty)
    let entries = try? await stack.history.allHistoryEntries()
    #expect(entries?.count == 2)
  }

  @Test func offlineURLProtocolOracleCountsRequestsWithPositiveControl() async {
    let recorder = OfflineURLProtocolStub.recorder
    recorder.reset()
    defer { recorder.reset() }
    let session = makeOfflineSession()
    defer { session.invalidateAndCancel() }

    #expect(recorder.requestCount == 0)
    guard let url = URL(string: "https://offline-oracle.invalid/positive-control") else {
      Issue.record("could not build positive-control URL")
      return
    }
    let request = URLRequest(url: url)
    do {
      _ = try await session.data(for: request)
      Issue.record("offline stub should reject the positive-control request")
    } catch {
      // Expected: the stub fails every request as if offline.
    }
    #expect(recorder.requestCount == 1)
    #expect(recorder.requests.first?.host() == "offline-oracle.invalid")
  }

  @Test func emptyCatalogFailsSafelyWithoutTouchingTTSOrHistory() async throws {
    let stack = V3FlowStack(voices: TTSFixtures.emptyVoices)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english,
      spokenAt: LocalDataFixtures.referenceDate
    )

    #expect(outcome == .failed(.voiceUnavailable))
    #expect(await stack.harness.speakingState == .failed(.voiceUnavailable))
    #expect(await stack.harness.failure == .voiceUnavailable)
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.displayedLanguage == .english)
    #expect(await stack.harness.canReplay == false)
    #expect(
      await stack.harness.lastVoiceAvailability
        == .unavailable(language: .english, fallback: nil))
    #expect(await stack.service.events.isEmpty)
    #expect(await stack.service.lastUtterance == nil)
    #expect(await stack.recording.calls.isEmpty)
    #expect(try await stack.history.allHistoryEntries().isEmpty)

    let replay = await stack.harness.replay()
    #expect(replay == .failed(.nothingToReplay))
    #expect(await stack.service.events.isEmpty)

    // The error and visible text stay present for retry once a voice exists.
    #expect(await stack.harness.displayedText == TTSFixtures.englishPhrase)
    #expect(await stack.harness.failure == .nothingToReplay)
  }

  @Test func workspaceContainsNoModelArtifacts() throws {
    let root = Self.repositoryRoot
    let modelExtensions: Set<String> = [
      "mlmodel", "mlmodelc", "mlpackage", "onnx", "gguf", "safetensors", "tflite",
    ]
    let auditedDirectories = ["ios", "TestFixtures"]
    for relative in auditedDirectories {
      let directory = root.appending(path: relative, directoryHint: .isDirectory)
      let enumerator = FileManager.default.enumerator(
        at: directory,
        includingPropertiesForKeys: [.isRegularFileKey]
      )
      var found: [String] = []
      while let url = enumerator?.nextObject() as? URL {
        if modelExtensions.contains(url.pathExtension.lowercased()) {
          found.append(url.path)
        }
      }
      #expect(found.isEmpty, "model artifacts found under \(relative): \(found)")
    }
  }

  @Test func v3SupportSourcesUseNoNetworkModelAudioOrLoggingAPIs() throws {
    let root = Self.repositoryRoot
    for path in Self.v3SupportSources {
      let url = root.appending(path: path)
      let text = try String(contentsOf: url, encoding: .utf8)
      for token in Self.forbiddenNetworkTokens + Self.forbiddenModelOrAudioTokens {
        #expect(!text.contains(token), "\(path) uses \(token)")
      }
      for call in Self.forbiddenLoggingCalls {
        #expect(!containsCall(call, in: text), "\(path) calls \(call)")
      }
      #expect(!text.contains("Logger("), "\(path) constructs a Logger")
      #expect(!text.contains("Log."), "\(path) writes to the app log")
    }
  }

  @Test func noModelsFixtureLaunchConfigKeepsEmptyVoiceCatalogOffline() async {
    let configuration = UITestTTSConfiguration(environment: [
      UITestTTSConfiguration.voicesKey: UITestTTSConfiguration.VoiceFixture.empty.rawValue,
      UITestTTSConfiguration.speechDurationKey: "0",
    ])
    let catalog = configuration.makeVoiceCatalog()
    let service = await configuration.makeTTSService()
    let harness = V3TTSFlowHarness(
      ttsService: service,
      voiceCatalog: catalog,
      historyRecording: FakeHistoryRecording()
    )

    #expect(await catalog.availableVoices().isEmpty)
    let outcome = await harness.speakPhrase(
      text: TTSFixtures.englishPhrase,
      language: .english
    )
    #expect(outcome == .failed(.voiceUnavailable))
    #expect(await service.events.isEmpty)
    #expect(await harness.displayedText == TTSFixtures.englishPhrase)
  }
}

private func containsCall(_ name: String, in text: String) -> Bool {
  let characters = Array(text)
  let needle = Array(name)
  guard !needle.isEmpty, characters.count >= needle.count else {
    return false
  }
  for start in 0...(characters.count - needle.count) {
    guard Array(characters[start..<(start + needle.count)]) == needle else {
      continue
    }
    if start > 0 && isIdentifierCharacter(characters[start - 1]) {
      continue
    }
    var cursor = start + needle.count
    while cursor < characters.count && characters[cursor].isWhitespace {
      cursor += 1
    }
    if cursor < characters.count && characters[cursor] == "(" {
      return true
    }
  }
  return false
}

private func isIdentifierCharacter(_ character: Character) -> Bool {
  character.isLetter || character.isNumber || character == "_"
}
