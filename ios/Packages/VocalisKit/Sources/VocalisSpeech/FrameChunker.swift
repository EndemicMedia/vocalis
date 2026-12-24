import Foundation
import VocalisContracts

/// Cuts a stream of 16 kHz samples into frames of one size.
public struct FrameChunker: Sendable {
  /// 32 ms (`17` section 4.3).
  public static let frameLength = 512

  private var rest: [Float] = []
  private var count = 0

  public init() {}

  public mutating func add(_ samples: [Float]) -> [AudioFrame] {
    rest += samples
    var frames: [AudioFrame] = []
    var start = 0
    while rest.count - start >= Self.frameLength {
      frames.append(
        AudioFrame(
          samples: Array(rest[start..<(start + Self.frameLength)]),
          time: Double(count) / Double(PCMAudio.sampleRate)))
      start += Self.frameLength
      count += Self.frameLength
    }
    rest.removeFirst(start)
    return frames
  }
}
