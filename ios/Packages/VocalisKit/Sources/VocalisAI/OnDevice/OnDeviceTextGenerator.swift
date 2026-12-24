import VocalisContracts

/// One call to the on-device model.
public struct OnDeviceTextRequest: Hashable, Sendable {
  public var instructions: String
  public var prompt: String
  public var maximumTokens: Int
  public var temperature: Double

  public init(instructions: String, prompt: String, maximumTokens: Int, temperature: Double) {
    self.instructions = instructions
    self.prompt = prompt
    self.maximumTokens = maximumTokens
    self.temperature = temperature
  }
}

/// Content-free failures of one call (NFR-023).
public enum OnDeviceTextError: Error, Hashable, Sendable {
  /// A safety guardrail or the model itself declined.
  case refused
  case unavailable(OnDeviceModelUnavailableReason)
  case tooLong
  case failed
  case timedOut
}

/// The narrow seam around the platform model, so that everything above it is
/// plain Swift. Cancelling the calling task should stop the call.
public protocol OnDeviceTextGenerating: Sendable {
  /// - Parameter language: `nil` asks about the model alone.
  func availability(for language: LanguageTag?) -> OnDeviceModelAvailability

  func generate(_ request: OnDeviceTextRequest) async throws -> String
}

/// Used where there is no platform model.
public struct UnavailableTextGenerator: OnDeviceTextGenerating {
  public let reason: OnDeviceModelUnavailableReason

  public init(reason: OnDeviceModelUnavailableReason = .systemTooOld) {
    self.reason = reason
  }

  public func availability(for language: LanguageTag?) -> OnDeviceModelAvailability {
    .unavailable(reason)
  }

  public func generate(_ request: OnDeviceTextRequest) async throws -> String {
    throw OnDeviceTextError.unavailable(reason)
  }
}

extension OnDeviceTextGenerating {
  /// ``generate(_:)`` bounded by `timeout`. Returns at the deadline or on
  /// cancellation even if the model is slow to stop.
  func generate(_ request: OnDeviceTextRequest, timeout: Duration?) async throws -> String {
    let (results, continuation) = AsyncStream.makeStream(of: Result<String, any Error>.self)
    let work = Task {
      do {
        continuation.yield(.success(try await generate(request)))
      } catch {
        continuation.yield(.failure(error))
      }
    }
    let timer = timeout.map { timeout in
      Task {
        guard (try? await Task.sleep(for: timeout)) != nil else { return }
        continuation.yield(.failure(OnDeviceTextError.timedOut))
      }
    }
    defer {
      work.cancel()
      timer?.cancel()
    }
    // Iteration ends with `nil` when the calling task is cancelled.
    var iterator = results.makeAsyncIterator()
    let first = await iterator.next()
    guard let first, !Task.isCancelled else { throw CancellationError() }
    return try first.get()
  }
}
