import Foundation
import VocalisContracts

/// Speech output that holds the speech input while it plays, so the app never
/// hears itself. Every place that speaks while listening may run goes through
/// one instance.
public actor HalfDuplexTTSService: TTSService {
  private let base: any TTSService
  private let input: any SpeechInput
  private var playing = 0
  public nonisolated let origin: ServiceOrigin

  public init(base: any TTSService, input: any SpeechInput) {
    self.base = base
    self.input = input
    origin = base.origin
  }

  public var speakingState: TTSSpeakingState {
    get async { await base.speakingState }
  }

  public func speak(_ utterance: TTSUtterance) async throws(TTSError) {
    await hold()
    do {
      try await base.speak(utterance)
    } catch {
      await release()
      throw error
    }
    await release()
  }

  public func stop() async {
    await base.stop()
  }

  public func replay() async throws(TTSError) {
    await hold()
    do {
      try await base.replay()
    } catch {
      await release()
      throw error
    }
    await release()
  }

  private func hold() async {
    playing += 1
    // Holding never starts capture, so it cannot fail.
    try? await input.setHeld(true)
  }

  private func release() async {
    playing -= 1
    // A failed restart is reported by the input as an interruption.
    if playing == 0 { try? await input.setHeld(false) }
  }
}
