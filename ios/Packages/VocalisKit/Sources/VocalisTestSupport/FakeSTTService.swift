#if DEBUG
  import Foundation
  import VocalisContracts

  /// One scripted transcription outcome.
  public enum FakeSTTResponse: Hashable, Sendable {
    case result(STTResult)
    case failure(STTError)
    /// Wait for `cancel()` or task cancellation.
    case hang
  }

  /// FIFO script shared by the STT fakes. An empty script fails.
  private struct FakeSTTScript {
    var responses: [FakeSTTResponse]
    var hang: AsyncStream<Never>.Continuation?

    mutating func next() -> FakeSTTResponse {
      responses.isEmpty ? .failure(.transcriptionFailed) : responses.removeFirst()
    }

    mutating func startHang() -> AsyncStream<Never> {
      hang?.finish()
      let (stream, continuation) = AsyncStream<Never>.makeStream()
      hang = continuation
      return stream
    }

    mutating func cancel() {
      hang?.finish()
      hang = nil
    }
  }

  /// Scripted ``STTService``. Records request durations, never audio.
  public actor FakeSTTService: STTService {
    public nonisolated var origin: ServiceOrigin { .fake }
    public nonisolated let model: STTModelDescriptor
    public private(set) var requestedDurations: [TimeInterval] = []
    public private(set) var cancelCount = 0
    private var script: FakeSTTScript
    private var loadFailure: STTError?

    public static let defaultModel = STTModelDescriptor(
      id: "fake-stt", version: "1", languages: LanguageTag.mvpLanguages, maximumWindow: 15)

    public init(
      model: STTModelDescriptor = FakeSTTService.defaultModel,
      responses: [FakeSTTResponse] = [],
      loadFailure: STTError? = nil
    ) {
      self.model = model
      self.script = FakeSTTScript(responses: responses)
      self.loadFailure = loadFailure
    }

    public func load() async throws(STTError) {
      if let loadFailure { throw loadFailure }
    }

    public func transcribe(_ audio: PCMAudio, language: LanguageTag) async throws(STTError)
      -> STTResult
    {
      guard !Task.isCancelled else { throw .cancelled }
      requestedDurations.append(audio.duration)
      switch script.next() {
      case .result(let result): return result
      case .failure(let error): throw error
      case .hang:
        for await _ in script.startHang() {}
        throw .cancelled
      }
    }

    public func cancel() async {
      cancelCount += 1
      script.cancel()
    }

    public func unload() async {
      script.cancel()
    }
  }

  /// Scripted ``STTRouter``. It does no routing; V6-T07 owns the policy.
  public actor FakeSTTRouter: STTRouter {
    public nonisolated var origin: ServiceOrigin { .fake }
    public private(set) var requests: [STTRequest] = []
    public private(set) var cancelCount = 0
    private var script: FakeSTTScript

    public init(responses: [FakeSTTResponse] = []) {
      self.script = FakeSTTScript(responses: responses)
    }

    public func transcribe(_ request: STTRequest) async throws(STTError) -> STTResult {
      guard !Task.isCancelled else { throw .cancelled }
      requests.append(request)
      switch script.next() {
      case .result(let result): return result
      case .failure(let error): throw error
      case .hang:
        for await _ in script.startHang() {}
        throw .cancelled
      }
    }

    public func cancel() async {
      cancelCount += 1
      script.cancel()
    }
  }
#endif
