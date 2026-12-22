import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("V6 speech contracts (provisional)")
struct V6SpeechContractTests {
  private static let result = STTResult(transcript: "water please", modelID: "m", modelVersion: "1")

  @Test func fakesSatisfyProtocols() {
    let capture: any AudioCaptureService = FakeAudioCaptureService()
    let vad: any VADService = FakeVADService()
    let stt: any STTService = FakeSTTService()
    let router: any STTRouter = FakeSTTRouter()
    #expect([capture.origin, vad.origin, stt.origin, router.origin].allSatisfy { $0 == .fake })
    #expect(Self.result.confidence == nil)
  }

  @Test func captureNeedsPermissionAndCancelDiscards() async throws {
    let capture = FakeAudioCaptureService()
    await #expect(throws: AudioCaptureError.permissionDenied) { try await capture.start() }
    #expect(await capture.permissionRequestCount == 0)
    #expect(await capture.requestPermission() == .granted)
    try await capture.start()
    await capture.cancel()
    #expect(await !capture.isCapturing)
    await #expect(throws: AudioCaptureError.notCapturing) { _ = try await capture.stop() }
    try await capture.start()
    #expect(try await capture.stop() == SpeechAudioFixtures.short)
  }

  @Test func deniedPermissionBlocksCapture() async {
    let capture = FakeAudioCaptureService(grantsPermission: false)
    #expect(await capture.requestPermission() == .denied)
    await #expect(throws: AudioCaptureError.permissionDenied) { try await capture.start() }
  }

  @Test func segmentationDropsNoiseAndRespectsWindow() async throws {
    let vad = FakeVADService()
    #expect(try await vad.segment(SpeechAudioFixtures.silence, maximumDuration: 15).isEmpty)
    #expect(try await vad.segment(SpeechAudioFixtures.blip, maximumDuration: 15).isEmpty)
    let segments = try await vad.segment(SpeechAudioFixtures.long, maximumDuration: 15)
    #expect(segments.map(\.startTime) == [0, 15, 30])
    #expect(segments.map(\.audio.duration) == [15, 15, 10])
    await #expect(throws: VADError.invalidMaximumDuration) {
      _ = try await vad.segment(SpeechAudioFixtures.short, maximumDuration: .nan)
    }
  }

  @Test func hugeWindowKeepsOneWholeSegment() async throws {
    let vad = FakeVADService()
    for count in [4_801, 16_001, 33_333] {
      let audio = PCMAudio(samples: [Float](repeating: 0.5, count: count))
      let segments = try await vad.segment(audio, maximumDuration: .greatestFiniteMagnitude)
      #expect(segments.map(\.audio) == [audio])
    }
  }

  @Test func cancelledCallerGetsNoScriptedResult() async {
    let router = FakeSTTRouter(responses: [.result(Self.result)])
    let task = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try await router.transcribe(
        STTRequest(audio: SpeechAudioFixtures.short, language: .english))
    }
    await #expect(throws: STTError.cancelled) { _ = try await task.value }
  }

  @Test func scriptedOutcomesArriveInOrder() async throws {
    let router = FakeSTTRouter(responses: [.result(Self.result), .failure(.timedOut)])
    let request = STTRequest(audio: SpeechAudioFixtures.short, language: .brazilianPortuguese)
    #expect(try await router.transcribe(request) == Self.result)
    await #expect(throws: STTError.timedOut) { _ = try await router.transcribe(request) }
    #expect(await router.requests.count == 2)
  }

  @Test(.timeLimit(.minutes(1))) func cancelEndsHungTranscription() async {
    let stt = FakeSTTService(responses: [.hang])
    let task = Task { try await stt.transcribe(SpeechAudioFixtures.short, language: .english) }
    while await stt.requestedDurations.isEmpty { await Task.yield() }
    await stt.cancel()
    await #expect(throws: STTError.cancelled) { _ = try await task.value }
  }

  @Test(.timeLimit(.minutes(1))) func taskCancellationEndsHungRouter() async {
    let router = FakeSTTRouter(responses: [.hang])
    let task = Task {
      try await router.transcribe(
        STTRequest(audio: SpeechAudioFixtures.short, language: .english))
    }
    while await router.requests.isEmpty { await Task.yield() }
    task.cancel()
    await #expect(throws: STTError.cancelled) { _ = try await task.value }
  }

  @Test func uiAndContractsImportNoAudioOrModelFrameworks() throws {
    let sources = URL(filePath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
      .appending(path: "Sources")
    let banned = try Regex(#"(?m)^\s*(@\w+\s+)?import\s+(AVFoundation|AVFAudio|CoreML|MLX\w*)\b"#)
    var scanned = 0
    for target in ["VocalisContracts", "VocalisDesignSystem", "VocalisFeatures"] {
      let directory = sources.appending(path: target)
      for path in try FileManager.default.subpathsOfDirectory(atPath: directory.path)
      where path.hasSuffix(".swift") {
        let text = try String(contentsOf: directory.appending(path: path), encoding: .utf8)
        #expect(!text.contains(banned), "\(target)/\(path)")
        scanned += 1
      }
    }
    #expect(scanned > 0)
  }
}
