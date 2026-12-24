#if os(iOS)
  import AVFoundation
  import Foundation
  import VocalisContracts

  /// `AVAudioEngine` input converted to 16 kHz mono. Nothing is written to disk.
  public actor AppleAudioCapture: FrameStreamingCapture {
    public nonisolated var origin: ServiceOrigin { .live }

    /// Bound of the buffer of ``start()``: one minute.
    private static let maximumSamples = PCMAudio.sampleRate * 60

    private var engine: AVAudioEngine?
    private var continuation: AsyncStream<AudioFrame>.Continuation?
    private var observers: [any NSObjectProtocol] = []
    private var collector: Task<[Float], Never>?
    private var wasInterrupted = false
    private let meter = LevelMeter()

    public init() {}

    public var permission: MicrophonePermission {
      switch AVAudioApplication.shared.recordPermission {
      case .granted: .granted
      case .denied: .denied
      default: .undetermined
      }
    }

    public var isCapturing: Bool { engine != nil }

    public var inputLevel: Double? { engine == nil ? nil : meter.value }

    public func requestPermission() async -> MicrophonePermission {
      _ = await AVAudioApplication.requestRecordPermission()
      return permission
    }

    public func start() async throws(AudioCaptureError) {
      let frames = try await startStreaming()
      let limit = Self.maximumSamples
      collector = Task {
        var samples: [Float] = []
        for await frame in frames where samples.count < limit {
          samples += frame.samples
        }
        return samples
      }
    }

    public func startStreaming() async throws(AudioCaptureError) -> AsyncStream<AudioFrame> {
      guard permission == .granted else { throw .permissionDenied }
      guard engine == nil else { throw .alreadyCapturing }
      wasInterrupted = false
      let session = AVAudioSession.sharedInstance()
      do {
        try session.setCategory(
          .playAndRecord, mode: .default, options: [.defaultToSpeaker, .duckOthers])
        try session.setActive(true)
      } catch {
        throw .unavailable
      }
      let engine = AVAudioEngine()
      let input = engine.inputNode
      let format = input.outputFormat(forBus: 0)
      let (frames, continuation) = AsyncStream<AudioFrame>.makeStream(
        bufferingPolicy: .bufferingNewest(1_000))
      guard format.sampleRate > 0, format.channelCount > 0,
        let tap = TapProcessor(input: format, output: continuation, meter: meter)
      else {
        deactivate()
        throw .unavailable
      }
      input.installTap(onBus: 0, bufferSize: 1_024, format: format, block: tap.block())
      do {
        engine.prepare()
        try engine.start()
      } catch {
        input.removeTap(onBus: 0)
        deactivate()
        throw .unavailable
      }
      self.engine = engine
      self.continuation = continuation
      observe(engine)
      return frames
    }

    public func stop() async throws(AudioCaptureError) -> PCMAudio {
      if wasInterrupted {
        wasInterrupted = false
        collector = nil
        throw .interrupted
      }
      guard engine != nil, let collector else { throw .notCapturing }
      self.collector = nil
      tearDown()
      return PCMAudio(samples: await collector.value)
    }

    public func cancel() async {
      collector?.cancel()
      collector = nil
      wasInterrupted = false
      tearDown()
    }

    private func tearDown() {
      for observer in observers { NotificationCenter.default.removeObserver(observer) }
      observers = []
      guard let engine else { return }
      engine.inputNode.removeTap(onBus: 0)
      engine.stop()
      self.engine = nil
      continuation?.finish()
      continuation = nil
      deactivate()
    }

    private func deactivate() {
      try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func interrupted() {
      guard engine != nil else { return }
      wasInterrupted = true
      tearDown()
    }

    /// A configuration change stops the engine; one that leaves it running is
    /// ignored.
    private func configurationChanged() {
      if let engine, !engine.isRunning { interrupted() }
    }

    private func observe(_ engine: AVAudioEngine) {
      let center = NotificationCenter.default
      observers = [
        center.addObserver(
          forName: AVAudioSession.interruptionNotification, object: nil, queue: nil,
          using: Self.handler { [weak self] type in
            if type == AVAudioSession.InterruptionType.began.rawValue {
              await self?.interrupted()
            }
          }),
        center.addObserver(
          forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil,
          using: Self.handler { [weak self] _ in await self?.configurationChanged() }),
      ]
    }

    /// Built outside the actor, so it may run on any thread.
    private nonisolated static func handler(
      _ body: @escaping @Sendable (UInt?) async -> Void
    ) -> @Sendable (Notification) -> Void {
      { notification in
        let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        Task { await body(type) }
      }
    }
  }

  private final class LevelMeter: @unchecked Sendable {
    private let lock = NSLock()
    private var level = 0.0

    var value: Double {
      get { lock.withLock { level } }
      set { lock.withLock { level = newValue } }
    }
  }

  /// Used only by the tap, which the engine calls serially.
  private final class TapProcessor: @unchecked Sendable {
    private let converter: AVAudioConverter
    private let target: AVAudioFormat
    private let output: AsyncStream<AudioFrame>.Continuation
    private let meter: LevelMeter
    private var chunker = FrameChunker()

    init?(
      input: AVAudioFormat, output: AsyncStream<AudioFrame>.Continuation, meter: LevelMeter
    ) {
      guard
        let target = AVAudioFormat(
          commonFormat: .pcmFormatFloat32, sampleRate: Double(PCMAudio.sampleRate), channels: 1,
          interleaved: false),
        let converter = AVAudioConverter(from: input, to: target)
      else { return nil }
      self.converter = converter
      self.target = target
      self.output = output
      self.meter = meter
    }

    /// Built here, outside any actor: the engine calls it on an audio thread.
    func block() -> AVAudioNodeTapBlock {
      let block: @Sendable (AVAudioPCMBuffer, AVAudioTime) -> Void = { buffer, _ in
        self.process(buffer)
      }
      return block
    }

    private func process(_ buffer: AVAudioPCMBuffer) {
      let ratio = target.sampleRate / buffer.format.sampleRate
      let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 16
      guard let converted = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else {
        return
      }
      // The input block is called synchronously, on this thread.
      nonisolated(unsafe) var pending: AVAudioPCMBuffer? = buffer
      var error: NSError?
      let status = converter.convert(to: converted, error: &error) { _, inputStatus in
        guard let next = pending else {
          inputStatus.pointee = .noDataNow
          return nil
        }
        pending = nil
        inputStatus.pointee = .haveData
        return next
      }
      guard status != .error, let channel = converted.floatChannelData?[0] else { return }
      let samples = Array(
        UnsafeBufferPointer(start: channel, count: Int(converted.frameLength)))
      if !samples.isEmpty {
        let sum = samples.reduce(0.0) { $0 + Double($1) * Double($1) }
        meter.value = min((sum / Double(samples.count)).squareRoot(), 1)
      }
      for frame in chunker.add(samples) { output.yield(frame) }
    }
  }
#endif
