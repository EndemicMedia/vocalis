import Foundation
import Testing
import VocalisContracts
import VocalisSpeech
import VocalisTestSupport

private final class FakeSession: RecognitionSession, @unchecked Sendable {
  let assembly = RecognitionAssembly(modelID: "f", modelVersion: "1", language: .english)
  private let lock = NSLock()
  private var appended = 0
  private let text: String
  var partials: AsyncStream<String> { assembly.partials }
  var frameCount: Int { lock.withLock { appended } }

  init(text: String) { self.text = text }

  func append(_ frame: AudioFrame) { lock.withLock { appended += 1 } }

  func finish() async throws(STTError) -> STTResult {
    let text = text
    let assembly = assembly
    return try await assembly.finish(timeout: .seconds(5)) {
      assembly.receive(text, segmentConfidences: [0.8], endsStretch: false, isFinal: true)
    }
  }

  func cancel() { assembly.fail(.cancelled) }
}

private final class FakeRecognizer: StreamingSpeechRecognizer, @unchecked Sendable {
  private let lock = NSLock()
  private var made: [FakeSession] = []
  let state: RecognizerAvailability
  var sessions: [FakeSession] { lock.withLock { made } }

  init(state: RecognizerAvailability = .available) { self.state = state }

  func availability(for language: LanguageTag) -> RecognizerAvailability { state }

  func makeSession(language: LanguageTag) throws(STTError) -> any RecognitionSession {
    lock.withLock {
      let session = FakeSession(text: "turn \(made.count + 1)")
      made.append(session)
      return session
    }
  }
}

private actor FakeAuthorization {
  var requests = 0
  func count() { requests += 1 }
}

private struct FakeAuthorizer: SpeechRecognitionAuthorizing {
  var state = MicrophonePermission.granted
  let log = FakeAuthorization()
  func permission() -> MicrophonePermission { state }
  func requestPermission() async -> MicrophonePermission {
    await log.count()
    return state
  }
}

private actor FrameSource: FrameStreamingCapture {
  nonisolated var origin: ServiceOrigin { .fake }
  var permission: MicrophonePermission = .granted
  var isCapturing: Bool { continuation != nil }
  var inputLevel: Double? { nil }
  private var continuation: AsyncStream<AudioFrame>.Continuation?

  func requestPermission() async -> MicrophonePermission { permission }
  func start() async throws(AudioCaptureError) { throw .unavailable }
  func stop() async throws(AudioCaptureError) -> PCMAudio { throw .notCapturing }
  func cancel() async {
    continuation?.finish()
    continuation = nil
  }
  func startStreaming() async throws(AudioCaptureError) -> AsyncStream<AudioFrame> {
    let (stream, continuation) = AsyncStream<AudioFrame>.makeStream()
    self.continuation = continuation
    return stream
  }
  /// `loud` frames are speech to ``Loudness``.
  func send(loud: Bool, count: Int = 1) {
    for _ in 0..<count {
      continuation?.yield(
        AudioFrame(samples: [Float](repeating: loud ? 0.5 : 0, count: 1_600), time: 0))
    }
  }
  func interrupt() async { await cancel() }
}

private struct Loudness: FrameVoiceActivityDetecting {
  func process(_ frame: AudioFrame) -> VoiceActivity {
    VoiceActivity(isSpeech: frame.samples.first != 0, level: 0)
  }
}

/// Opens on the first speech frame and closes on the second silent one.
private struct TwoSilences: TurnEndpointing {
  private var isOpen = false
  private var silent = 0
  mutating func ingest(
    _ activity: VoiceActivity, at time: TimeInterval, duration: TimeInterval
  ) -> [TurnEvent] {
    if activity.isSpeech {
      silent = 0
      if isOpen { return [] }
      isOpen = true
      return [.speechStarted(at: time)]
    }
    silent += 1
    guard isOpen, silent == 2 else { return [] }
    isOpen = false
    return [.hardEndpoint(reason: .silence, at: time)]
  }
  mutating func closeNow(at time: TimeInterval) -> [TurnEvent] { [] }
  mutating func keepGoing() {}
  mutating func reset() { self = TwoSilences() }
}

private struct Stack {
  let source = FrameSource()
  let recognizer = FakeRecognizer()
  let controller: SpeechInputController

  init() {
    controller = SpeechInputController(
      capture: source, recognizer: recognizer, authorizer: FakeAuthorizer(),
      activity: Loudness(), endpointing: { _ in TwoSilences() })
  }

  /// Events up to and including the first that `isLast` accepts.
  func events(until isLast: (SpeechInputEvent) -> Bool) async -> [SpeechInputEvent] {
    var seen: [SpeechInputEvent] = []
    for await event in controller.events {
      switch event {
      case .level, .partial: continue
      default: seen.append(event)
      }
      if isLast(event) { break }
    }
    return seen
  }
}

private func isTranscript(_ event: SpeechInputEvent) -> Bool {
  if case .transcript = event { true } else { false }
}

@Suite("Speech input", .timeLimit(.minutes(1)))
struct SpeechInputTests {
  @Test func listeningTurnsSilenceIntoATranscriptAndStaysOn() async throws {
    let stack = Stack()
    try await stack.controller.startListening(language: .english)
    await stack.source.send(loud: true, count: 3)
    await stack.source.send(loud: false, count: 2)
    let events = await stack.events(until: isTranscript)
    let turn = SpeechTurn(id: 1, kind: .heard)
    #expect(events.contains(.started(turn)))
    #expect(events.contains(.closed(turn, .silence)))
    #expect(!events.contains(.microphone(isOn: false)))
    // Pre-roll frame included once: 3 loud and 2 silent.
    #expect(stack.recognizer.sessions.first?.frameCount == 5)
    #expect(await stack.source.isCapturing)
    await stack.controller.stop()
    #expect(await !stack.source.isCapturing)
  }

  @Test func answerAloneEndsWithDoneAndReleasesTheMicrophone() async throws {
    let stack = Stack()
    try await stack.controller.startAnswer(language: .english)
    await stack.source.send(loud: false, count: 3)
    await stack.controller.done()
    let events = await stack.events(until: isTranscript)
    #expect(events.contains(.closed(SpeechTurn(id: 1, kind: .answer), .userDone)))
    while await stack.source.isCapturing { await Task.yield() }
  }

  @Test func holdingReleasesTheMicrophoneAndResumes() async throws {
    let stack = Stack()
    try await stack.controller.startListening(language: .english)
    try await stack.controller.setHeld(true)
    #expect(await !stack.source.isCapturing)
    try await stack.controller.setHeld(false)
    #expect(await stack.source.isCapturing)
    await stack.controller.stop()
  }

  @Test func pausingAndResumingDuringAppSpeechKeepsTheMicrophoneOff() async throws {
    let stack = Stack()
    try await stack.controller.startListening(language: .english)
    try await stack.controller.setHeld(true)
    await stack.controller.pauseListening()
    try await stack.controller.startListening(language: .english)
    #expect(await !stack.source.isCapturing)
    try await stack.controller.setHeld(false)
    #expect(await stack.source.isCapturing)
    await stack.controller.stop()
  }

  @Test func interruptionStopsListeningAndSaysSo() async throws {
    let stack = Stack()
    try await stack.controller.startListening(language: .english)
    await stack.source.interrupt()
    let events = await stack.events(until: { $0 == .interrupted })
    #expect(events.last == .interrupted)
  }

  @Test func unsupportedLanguageNeverStartsTheMicrophone() async {
    let source = FrameSource()
    let controller = SpeechInputController(
      capture: source, recognizer: FakeRecognizer(state: .unsupported),
      authorizer: FakeAuthorizer(), activity: Loudness(), endpointing: { _ in TwoSilences() })
    await #expect(
      throws: SpeechInputError.notReady(.languageUnsupported(.brazilianPortuguese))
    ) {
      try await controller.startListening(language: .brazilianPortuguese)
    }
    #expect(await !source.isCapturing)
  }

  @Test func recognitionIsNotAskedForWhenTheMicrophoneIsRefused() async {
    let authorizer = FakeAuthorizer(state: .undetermined)
    let access = SpeechAccess(
      capture: FakeAudioCaptureService(grantsPermission: false), authorizer: authorizer,
      recognizer: FakeRecognizer())
    #expect(await access.readiness(for: .english) == .needsPermission)
    #expect(await access.request(for: .english) == .microphoneDenied)
    #expect(await authorizer.log.requests == 0)
  }

  @Test func textFromBeforeAPauseIsKept() async throws {
    let assembly = RecognitionAssembly(modelID: "m", modelVersion: "1", language: .english)
    assembly.receive("hello there", segmentConfidences: [0.5], endsStretch: true, isFinal: false)
    assembly.receive("how are", segmentConfidences: [0], endsStretch: false, isFinal: false)
    assembly.receive("how are you", segmentConfidences: [0.9], endsStretch: true, isFinal: false)
    assembly.receive("how are you", segmentConfidences: [0.9], endsStretch: false, isFinal: true)
    let result = try await assembly.finish(timeout: .seconds(5)) {}
    #expect(result.transcript == "hello there how are you")
    #expect(result.confidence?.value == 0.7)
  }

  @Test func silenceAndTimeoutAreFailures() async {
    let silent = RecognitionAssembly(modelID: "m", modelVersion: "1", language: .english)
    silent.fail(.noSpeech)
    await #expect(throws: STTError.noSpeech) {
      _ = try await silent.finish(timeout: .seconds(5)) {}
    }
    let hung = RecognitionAssembly(modelID: "m", modelVersion: "1", language: .english)
    await #expect(throws: STTError.timedOut) {
      _ = try await hung.finish(timeout: .milliseconds(10)) {}
    }
  }

  @Test func routerWithoutAUsableModelSaysSo() async {
    let router = SingleModelSTTRouter(
      service: FakeSTTService(responses: [.failure(.unsupportedLanguage(.english))]))
    await #expect(throws: STTError.noUsableModel) {
      _ = try await router.transcribe(
        STTRequest(audio: SpeechAudioFixtures.short, language: .english))
    }
  }

  @Test func chunkerCutsEqualFrames() {
    var chunker = FrameChunker()
    #expect(chunker.add([Float](repeating: 0, count: 500)).isEmpty)
    let frames = chunker.add([Float](repeating: 0, count: 600))
    #expect(frames.map(\.samples.count) == [512, 512])
    #expect(frames.map(\.time) == [0, 0.032])
  }
}
