import Testing
import VocalisContracts

@testable import VocalisTTS

/// Deterministic manual speech engine for adapter tests. No audio or
/// AVFoundation object is involved.
@MainActor
final class StubSpeechEngine: SpeechSynthesizing {
  private(set) var requests: [SpeechRequest] = []
  private(set) var stopCount = 0
  private var handlers: [@MainActor @Sendable (SpeechEngineEvent) -> Void] = []
  private var requestWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

  /// One-shot failure thrown by the next accepted `speak` call.
  var startFailure: SpeechEngineError?

  func speak(
    _ request: SpeechRequest,
    onEvent: @escaping @MainActor @Sendable (SpeechEngineEvent) -> Void
  ) throws(SpeechEngineError) {
    requests.append(request)
    resumeRequestWaiters()
    if let failure = startFailure {
      startFailure = nil
      throw failure
    }
    handlers.append(onEvent)
  }

  func stop() {
    stopCount += 1
  }

  /// Emits `event` through the handler registered by the nth successful speak.
  func emit(_ event: SpeechEngineEvent, handlerAt index: Int) {
    guard handlers.indices.contains(index) else {
      return
    }
    handlers[index](event)
  }

  /// Suspends until at least `count` requests reached the engine.
  func waitForRequests(atLeast count: Int) async {
    guard requests.count < count else {
      return
    }
    await withCheckedContinuation { continuation in
      requestWaiters.append((count: count, continuation: continuation))
    }
  }

  private func resumeRequestWaiters() {
    var pending: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    for waiter in requestWaiters {
      if waiter.count <= requests.count {
        waiter.continuation.resume()
      } else {
        pending.append(waiter)
      }
    }
    requestWaiters = pending
  }
}

/// Asserts `operation` throws `expected` and records an issue otherwise.
@MainActor
func expectTTSError(
  _ expected: TTSError,
  _ operation: () async throws -> Void
) async {
  do {
    try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as TTSError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}
