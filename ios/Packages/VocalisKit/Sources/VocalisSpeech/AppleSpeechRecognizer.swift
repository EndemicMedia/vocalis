#if os(iOS)
  import AVFoundation
  import Foundation
  import Speech
  import VocalisContracts

  /// Apple's `SFSpeechRecognizer`, on device only. A request that cannot run on
  /// the device is never made: audio does not go to a server.
  public struct AppleSpeechRecognizer: StreamingSpeechRecognizer {
    public static let modelID = "apple-sfspeech-on-device"
    private static let finishTimeout = Duration.seconds(10)

    public init() {}

    /// The system version is the model version: Apple ships it with the OS.
    public static var modelVersion: String {
      let version = ProcessInfo.processInfo.operatingSystemVersion
      return "\(version.majorVersion).\(version.minorVersion)"
    }

    public static var model: STTModelDescriptor {
      STTModelDescriptor(
        id: modelID, version: modelVersion, languages: LanguageTag.mvpLanguages,
        maximumWindow: 60)
    }

    public func availability(for language: LanguageTag) -> RecognizerAvailability {
      guard let recognizer = Self.recognizer(for: language),
        recognizer.supportsOnDeviceRecognition
      else { return .unsupported }
      return recognizer.isAvailable ? .available : .temporarilyUnavailable
    }

    public func makeSession(language: LanguageTag) throws(STTError) -> any RecognitionSession {
      guard let recognizer = Self.recognizer(for: language),
        recognizer.supportsOnDeviceRecognition
      else { throw .unsupportedLanguage(language) }
      guard recognizer.isAvailable else { throw .modelUnavailable(modelID: Self.modelID) }
      return AppleRecognitionSession(
        recognizer: recognizer,
        assembly: RecognitionAssembly(
          modelID: Self.modelID, modelVersion: Self.modelVersion, language: language),
        timeout: Self.finishTimeout)
    }

    /// The person's own variant of the language when Apple supports it,
    /// otherwise the usual one. Never another language.
    static func recognizer(for language: LanguageTag) -> SFSpeechRecognizer? {
      let wanted = language.rawValue
      let base = String(wanted.prefix { $0 != "-" })
      let supported = Set(
        SFSpeechRecognizer.supportedLocales().map {
          $0.identifier.replacingOccurrences(of: "_", with: "-")
        })
      var candidates: [String] = []
      if wanted.contains("-") {
        candidates = [wanted]
      } else {
        candidates = Locale.preferredLanguages.filter { $0.hasPrefix(base + "-") }
        candidates.append(base == "en" ? "en-US" : base)
      }
      guard let identifier = candidates.first(where: supported.contains) else { return nil }
      return SFSpeechRecognizer(locale: Locale(identifier: identifier))
    }
  }

  /// The request and task are used only under `lock`.
  private final class AppleRecognitionSession: RecognitionSession, @unchecked Sendable {
    private let lock = NSLock()
    private let recognizer: SFSpeechRecognizer
    private let request = SFSpeechAudioBufferRecognitionRequest()
    private let assembly: RecognitionAssembly
    private let timeout: Duration
    private var task: SFSpeechRecognitionTask?

    var partials: AsyncStream<String> { assembly.partials }

    init(recognizer: SFSpeechRecognizer, assembly: RecognitionAssembly, timeout: Duration) {
      self.recognizer = recognizer
      self.assembly = assembly
      self.timeout = timeout
      request.requiresOnDeviceRecognition = true
      request.shouldReportPartialResults = true
      request.addsPunctuation = true
      request.taskHint = .dictation
      recognizer.queue = OperationQueue()
      task = recognizer.recognitionTask(with: request, resultHandler: Self.handler(assembly))
    }

    /// Built outside any actor: Speech calls it on its own queue.
    private static func handler(
      _ assembly: RecognitionAssembly
    ) -> @Sendable (SFSpeechRecognitionResult?, (any Error)?) -> Void {
      { result, error in
        if let result {
          let best = result.bestTranscription
          assembly.receive(
            best.formattedString,
            segmentConfidences: best.segments.map { Double($0.confidence) },
            endsStretch: result.speechRecognitionMetadata != nil,
            isFinal: result.isFinal)
        }
        if let error {
          let code = error as NSError
          // 1110 in this domain is "no speech detected".
          let isSilence = code.domain == "kAFAssistantErrorDomain" && code.code == 1110
          assembly.fail(isSilence ? .noSpeech : .transcriptionFailed)
        }
      }
    }

    func append(_ frame: AudioFrame) {
      guard
        let format = AVAudioFormat(
          commonFormat: .pcmFormatFloat32, sampleRate: Double(PCMAudio.sampleRate), channels: 1,
          interleaved: false),
        let buffer = AVAudioPCMBuffer(
          pcmFormat: format, frameCapacity: AVAudioFrameCount(frame.samples.count)),
        let channel = buffer.floatChannelData?[0]
      else { return }
      frame.samples.withUnsafeBufferPointer { source in
        if let base = source.baseAddress { channel.update(from: base, count: source.count) }
      }
      buffer.frameLength = AVAudioFrameCount(frame.samples.count)
      assembly.addAudio(duration: frame.duration)
      lock.withLock { request.append(buffer) }
    }

    func finish() async throws(STTError) -> STTResult {
      defer { release() }
      return try await assembly.finish(timeout: timeout) {
        lock.withLock { request.endAudio() }
      }
    }

    func cancel() {
      assembly.fail(.cancelled)
      release()
    }

    private func release() {
      lock.withLock {
        task?.cancel()
        task = nil
      }
    }
  }

  public struct AppleSpeechAuthorizer: SpeechRecognitionAuthorizing {
    public init() {}

    public func permission() -> MicrophonePermission {
      Self.permission(SFSpeechRecognizer.authorizationStatus())
    }

    public func requestPermission() async -> MicrophonePermission {
      await withCheckedContinuation { continuation in
        SFSpeechRecognizer.requestAuthorization(Self.handler(continuation))
      }
    }

    /// Built outside any actor: the answer arrives on a background queue.
    private static func handler(
      _ continuation: CheckedContinuation<MicrophonePermission, Never>
    ) -> @Sendable (SFSpeechRecognizerAuthorizationStatus) -> Void {
      { continuation.resume(returning: permission($0)) }
    }

    private static func permission(
      _ status: SFSpeechRecognizerAuthorizationStatus
    ) -> MicrophonePermission {
      switch status {
      case .authorized: .granted
      case .notDetermined: .undetermined
      default: .denied
      }
    }
  }

  extension SpeechInputController {
    /// The controller on this iPad's microphone and recognizer.
    public static func onDevice(
      activity: any FrameVoiceActivityDetecting,
      endpointing: @escaping @Sendable (EndpointingProfile) -> any TurnEndpointing
    ) -> SpeechInputController {
      SpeechInputController(
        capture: AppleAudioCapture(), recognizer: AppleSpeechRecognizer(),
        authorizer: AppleSpeechAuthorizer(), activity: activity, endpointing: endpointing)
    }
  }
#endif
