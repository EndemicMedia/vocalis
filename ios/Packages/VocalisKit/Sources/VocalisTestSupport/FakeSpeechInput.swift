#if DEBUG
  import Foundation
  import VocalisContracts

  /// A scripted ``SpeechInput``: no microphone and no recognizer.
  ///
  /// An answer turn opens with ``startAnswer(language:profile:)``; ``done()``
  /// closes it and delivers the next scripted answer, or "nothing heard" when
  /// none is left. ``hear(_:)`` delivers a line of another person.
  public actor FakeSpeechInput: SpeechInput {
    public enum Call: Hashable, Sendable {
      case requestAccess
      case startListening(LanguageTag)
      case pauseListening
      case startAnswer(LanguageTag)
      case done
      case keepGoing
      case discard
      case stop
      case setHeld(Bool)
    }

    public nonisolated var origin: ServiceOrigin { .fake }
    public nonisolated let events: AsyncStream<SpeechInputEvent>

    public private(set) var calls: [Call] = []
    private nonisolated let output: AsyncStream<SpeechInputEvent>.Continuation
    private var state: SpeechReadiness
    private let stateAfterRequest: SpeechReadiness
    private var answers: [STTResult]
    private var open: SpeechTurn?
    private var nextID = 0
    private var linesHeardOnFirstListen: [String]

    /// - Parameter heardWhenListeningStarts: Lines other people say as soon as
    ///   listening first starts, for UI tests that need a question to answer.
    public init(
      readiness: SpeechReadiness = .ready,
      readinessAfterRequest: SpeechReadiness = .ready,
      answers: [STTResult] = [],
      heardWhenListeningStarts: [String] = []
    ) {
      state = readiness
      stateAfterRequest = readinessAfterRequest
      self.answers = answers
      linesHeardOnFirstListen = heardWhenListeningStarts
      (events, output) = AsyncStream<SpeechInputEvent>.makeStream()
    }

    /// A result as a recognizer would report it.
    public static func result(_ text: String, confidence: Double? = nil) -> STTResult {
      STTResult(
        transcript: text, modelID: "fake", modelVersion: "1",
        confidence: confidence.map { STTConfidence(value: $0, source: .model) })
    }

    public nonisolated func send(_ event: SpeechInputEvent) {
      output.yield(event)
    }

    /// Another person said `text`.
    public func hear(_ text: String) {
      nextID += 1
      let turn = SpeechTurn(id: nextID, kind: .heard)
      output.yield(.started(turn))
      output.yield(.closed(turn, .silence))
      output.yield(.transcript(turn, Self.result(text)))
    }

    public func readiness(for language: LanguageTag) async -> SpeechReadiness { state }

    public func requestAccess(for language: LanguageTag) async -> SpeechReadiness {
      calls.append(.requestAccess)
      state = stateAfterRequest
      return state
    }

    public func startListening(language: LanguageTag, profile: EndpointingProfile)
      async throws(SpeechInputError)
    {
      calls.append(.startListening(language))
      guard state == .ready else { throw .notReady(state) }
      output.yield(.microphone(isOn: true))
      let lines = linesHeardOnFirstListen
      linesHeardOnFirstListen = []
      for line in lines { hear(line) }
    }

    public func pauseListening() async {
      calls.append(.pauseListening)
      open = nil
      output.yield(.microphone(isOn: false))
    }

    public func startAnswer(language: LanguageTag, profile: EndpointingProfile)
      async throws(SpeechInputError)
    {
      calls.append(.startAnswer(language))
      guard state == .ready else { throw .notReady(state) }
      nextID += 1
      let turn = SpeechTurn(id: nextID, kind: .answer)
      open = turn
      output.yield(.started(turn))
    }

    public func done() async {
      calls.append(.done)
      guard let turn = open else { return }
      open = nil
      output.yield(.closed(turn, .userDone))
      if answers.isEmpty {
        output.yield(.failed(turn, .noSpeech))
      } else {
        output.yield(.transcript(turn, answers.removeFirst()))
      }
    }

    public func keepGoing() async { calls.append(.keepGoing) }

    public func discard() async {
      calls.append(.discard)
      open = nil
    }

    public func stop() async {
      calls.append(.stop)
      open = nil
      output.yield(.microphone(isOn: false))
    }

    public func setHeld(_ held: Bool) async throws(SpeechInputError) {
      calls.append(.setHeld(held))
    }
  }
#endif
