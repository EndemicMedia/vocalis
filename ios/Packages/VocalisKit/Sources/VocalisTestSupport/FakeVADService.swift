#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic boundaries without signal analysis: all-zero or sub-minimum
  /// audio gives nothing, anything else is cut every `maximumDuration`.
  public actor FakeVADService: VADService {
    public nonisolated var origin: ServiceOrigin { .fake }
    public private(set) var cancelCount = 0

    public init() {}

    public func segment(_ audio: PCMAudio, maximumDuration: TimeInterval) async throws(VADError)
      -> [SpeechSegment]
    {
      guard maximumDuration.isFinite, maximumDuration >= VADLimits.minimumSpeechDuration else {
        throw .invalidMaximumDuration
      }
      guard !Task.isCancelled else { throw .cancelled }
      guard audio.duration >= VADLimits.minimumSpeechDuration,
        audio.samples.contains(where: { $0 != 0 })
      else { return [] }
      // Clamp in samples: a duration round trip can lose one, and a huge limit
      // does not fit in Int.
      let window = Int(
        min(maximumDuration * Double(PCMAudio.sampleRate), Double(audio.samples.count)))
      return stride(from: 0, to: audio.samples.count, by: window).map { start in
        let end = min(start + window, audio.samples.count)
        return SpeechSegment(
          audio: PCMAudio(samples: Array(audio.samples[start..<end])),
          startTime: Double(start) / Double(PCMAudio.sampleRate))
      }
    }

    public func cancel() async {
      cancelCount += 1
    }
  }
#endif
