import Foundation
import VocalisContracts

/// Whose turn it is.
public enum SpeechTurnKind: String, Hashable, Sendable {
  /// Heard while listening to the conversation.
  case heard
  /// The user opened it with "Answer by voice".
  case answer
}

public struct SpeechTurn: Hashable, Sendable {
  public var id: Int
  public var kind: SpeechTurnKind

  public init(id: Int, kind: SpeechTurnKind) {
    self.id = id
    self.kind = kind
  }
}

/// What speech input reports. Every turn that was reported as started ends with
/// `transcript` or `failed`, unless it is discarded.
public enum SpeechInputEvent: Hashable, Sendable {
  case microphone(isOn: Bool)
  /// Input level, 0 to 1.
  case level(Double)
  case started(SpeechTurn)
  case partial(SpeechTurn, String)
  case softEndpoint(SpeechTurn)
  case closed(SpeechTurn, TurnEndReason)
  case transcript(SpeechTurn, STTResult)
  case failed(SpeechTurn, STTError)
  /// The system took the microphone away. Listening does not restart itself.
  case interrupted
}

public enum SpeechInputError: Error, Hashable, Sendable {
  case notReady(SpeechReadiness)
  case capture(AudioCaptureError)
}

/// Microphone, turn detection and on-device recognition together.
///
/// Audio stays in memory: a short pre-roll, and what the recognizer of the open
/// turn holds. Consume ``events`` from one place.
public actor SpeechInputController {
  public nonisolated let events: AsyncStream<SpeechInputEvent>

  /// Frames ignored after Vocalis stops speaking, so its tail is not heard.
  public static let echoTail: TimeInterval = 0.3
  /// Longest answer: under Apple's one-minute plan for a recognition request.
  public static let maximumAnswer: TimeInterval = 55

  private let output: AsyncStream<SpeechInputEvent>.Continuation
  private let capture: any FrameStreamingCapture
  private let recognizer: any StreamingSpeechRecognizer
  private let access: SpeechAccess
  private var activity: any FrameVoiceActivityDetecting
  private let makeEndpointing: @Sendable (EndpointingProfile) -> any TurnEndpointing

  private var language = LanguageTag.english
  private var profile = EndpointingProfile.standard
  private var endpointing: any TurnEndpointing
  private var isListening = false
  private var isHeld = false
  private var isCapturing = false
  /// Changes whenever capture stops, so a late frame or start is dropped.
  private var generation = 0
  private var clock: TimeInterval = 0
  private var deafUntil: TimeInterval = 0
  private var recent: [AudioFrame] = []
  private var open: Open?
  private var nextID = 0
  private var pending: [Int: Task<Void, Never>] = [:]
  private var lastFinal: Task<Void, Never>?

  private struct Open {
    var turn: SpeechTurn
    var session: any RecognitionSession
    var partials: Task<Void, Never>
    var startedAt: TimeInterval
  }

  public init(
    capture: any FrameStreamingCapture,
    recognizer: any StreamingSpeechRecognizer,
    authorizer: any SpeechRecognitionAuthorizing,
    activity: any FrameVoiceActivityDetecting,
    endpointing: @escaping @Sendable (EndpointingProfile) -> any TurnEndpointing
  ) {
    self.capture = capture
    self.recognizer = recognizer
    access = SpeechAccess(capture: capture, authorizer: authorizer, recognizer: recognizer)
    self.activity = activity
    makeEndpointing = endpointing
    self.endpointing = endpointing(.standard)
    (events, output) = AsyncStream<SpeechInputEvent>.makeStream()
  }

  public func readiness(for language: LanguageTag) async -> SpeechReadiness {
    await access.readiness(for: language)
  }

  /// The only call that may show a permission prompt.
  public func requestAccess(for language: LanguageTag) async -> SpeechReadiness {
    await access.request(for: language)
  }

  /// Listens to the conversation until ``stop()``.
  public func startListening(language: LanguageTag, profile: EndpointingProfile = .standard)
    async throws(SpeechInputError)
  {
    try await check(language)
    configure(language, profile)
    isListening = true
    if !isHeld { try await startCapture() }
  }

  /// "Answer by voice": records from now until ``done()`` or silence. Without
  /// listening, the microphone is on for this answer only.
  public func startAnswer(language: LanguageTag, profile: EndpointingProfile = .standard)
    async throws(SpeechInputError)
  {
    try await check(language)
    // What was being heard is finished as its own turn.
    if open?.turn.kind == .heard { close(.userDone) }
    discardOpenTurn()
    isHeld = false
    configure(language, profile)
    if !isCapturing { try await startCapture() }
    guard isCapturing else { return }
    openTurn(.answer, from: clock)
  }

  /// The "done" control.
  public func done() {
    guard open != nil else { return }
    close(.userDone)
  }

  public func keepGoing() {
    endpointing.keepGoing()
  }

  /// Drops the open turn and any result not yet delivered.
  public func discard() async {
    discardOpenTurn()
    for task in pending.values { task.cancel() }
    pending = [:]
    lastFinal = nil
    if !isListening { await stopCapture() }
  }

  /// Turns the microphone off and drops everything not yet delivered.
  public func stop() async {
    isListening = false
    isHeld = false
    await discard()
    await stopCapture()
  }

  /// Half-duplex: call with `true` before Vocalis speaks and `false` after. The
  /// microphone is released meanwhile, so the voice can use the audio session.
  public func setHeld(_ held: Bool) async throws(SpeechInputError) {
    guard held != isHeld else { return }
    isHeld = held
    if held {
      discardOpenTurn()
      await stopCapture()
    } else if isListening {
      try await startCapture()
      deafUntil = clock + Self.echoTail
    }
  }

  // MARK: Capture

  private func check(_ language: LanguageTag) async throws(SpeechInputError) {
    let readiness = await access.readiness(for: language)
    guard readiness == .ready else { throw .notReady(readiness) }
  }

  private func configure(_ language: LanguageTag, _ profile: EndpointingProfile) {
    self.language = language
    self.profile = profile
    endpointing = makeEndpointing(profile)
  }

  private func startCapture() async throws(SpeechInputError) {
    guard !isCapturing else { return }
    isCapturing = true
    generation += 1
    let mine = generation
    let frames: AsyncStream<AudioFrame>
    do {
      frames = try await capture.startStreaming()
    } catch {
      if mine == generation { isCapturing = false }
      throw .capture(error)
    }
    guard mine == generation else {
      // Stopped while starting.
      if !isCapturing { await capture.cancel() }
      return
    }
    recent = []
    deafUntil = 0
    endpointing.reset()
    output.yield(.microphone(isOn: true))
    Task { [weak self] in
      for await frame in frames {
        await self?.ingest(frame, mine)
      }
      await self?.framesEnded(mine)
    }
  }

  private func stopCapture() async {
    guard isCapturing else { return }
    isCapturing = false
    generation += 1
    recent = []
    endpointing.reset()
    output.yield(.microphone(isOn: false))
    await capture.cancel()
  }

  private func framesEnded(_ mine: Int) async {
    guard mine == generation else { return }
    isListening = false
    if open != nil { close(.userDone) }
    await stopCapture()
    output.yield(.interrupted)
  }

  // MARK: Turns

  private func ingest(_ frame: AudioFrame, _ mine: Int) async {
    guard mine == generation else { return }
    // Frame times restart with every capture; turns use one clock.
    let start = clock
    clock += frame.duration
    guard start >= deafUntil else { return }
    let timed = AudioFrame(samples: frame.samples, time: start)
    let voice = activity.process(timed)
    output.yield(.level(voice.level))
    recent.append(timed)
    recent.removeAll { $0.time < clock - profile.preRoll - profile.minimumSpeech - 0.5 }
    open?.session.append(timed)

    for event in endpointing.ingest(voice, at: start, duration: frame.duration) {
      switch event {
      case .speechStarted(let at):
        if open == nil, isListening { openTurn(.heard, from: at) }
      case .softEndpoint:
        if let open { output.yield(.softEndpoint(open.turn)) }
      case .speechResumed:
        break
      case .hardEndpoint(let reason, _):
        // A long answer is bounded below, not cut by the detector.
        if open?.turn.kind == .answer, reason == .maximumDuration { break }
        close(reason)
      }
    }
    if let open, open.turn.kind == .answer, clock - open.startedAt >= Self.maximumAnswer {
      close(.maximumDuration)
    }
    if !isListening, open == nil { await stopCapture() }
  }

  private func openTurn(_ kind: SpeechTurnKind, from time: TimeInterval) {
    nextID += 1
    let turn = SpeechTurn(id: nextID, kind: kind)
    let session: any RecognitionSession
    do {
      session = try recognizer.makeSession(language: language)
    } catch {
      output.yield(.failed(turn, error))
      return
    }
    let partials = session.partials
    let output = output
    let forwarding = Task {
      for await text in partials where !Task.isCancelled {
        output.yield(.partial(turn, text))
      }
    }
    open = Open(turn: turn, session: session, partials: forwarding, startedAt: clock)
    output.yield(.started(turn))
    if kind == .heard {
      for frame in recent where frame.time + frame.duration > time { session.append(frame) }
    }
  }

  private func close(_ reason: TurnEndReason) {
    guard let closing = open else { return }
    open = nil
    endpointing.reset()
    recent = []
    let turn = closing.turn
    let session = closing.session
    output.yield(.closed(turn, reason))
    let previous = lastFinal
    let output = output
    let task = Task { [weak self] in
      // Results arrive in the order the turns closed.
      let final: Result<STTResult, STTError>
      do throws(STTError) {
        final = .success(try await session.finish())
      } catch {
        final = .failure(error)
      }
      await previous?.value
      closing.partials.cancel()
      guard !Task.isCancelled else { return }
      switch final {
      case .success(let result): output.yield(.transcript(turn, result))
      case .failure(let error): output.yield(.failed(turn, error))
      }
      await self?.delivered(turn.id)
    }
    pending[turn.id] = task
    lastFinal = task
    // An answer-only capture ends with its turn.
    if !isListening {
      let mine = generation
      Task { await self.stopAfterAnswer(mine) }
    }
  }

  private func stopAfterAnswer(_ mine: Int) async {
    if mine == generation, !isListening, open == nil { await stopCapture() }
  }

  private func delivered(_ id: Int) {
    pending[id] = nil
  }

  private func discardOpenTurn() {
    open?.partials.cancel()
    open?.session.cancel()
    open = nil
    endpointing.reset()
  }
}
