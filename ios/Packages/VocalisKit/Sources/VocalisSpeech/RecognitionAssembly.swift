import Foundation
import VocalisContracts

/// Builds one result from a recognizer's callbacks. Platform free.
///
/// On-device recognition can start its text again after a pause (reported on
/// Apple's developer forums for iOS 18). A result that carries recognition
/// metadata ends such a stretch, so its text is kept and later text is added
/// after it.
public final class RecognitionAssembly: @unchecked Sendable {
  public let partials: AsyncStream<String>

  private let partialsContinuation: AsyncStream<String>.Continuation
  private let lock = NSLock()
  private let modelID: String
  private let modelVersion: String
  private let language: LanguageTag
  // Guarded by `lock`.
  private var committed: [String] = []
  private var current = ""
  private var confidences: [Double] = []
  private var currentConfidences: [Double] = []
  private var outcome: Result<STTResult, STTError>?
  private var waiter: CheckedContinuation<Result<STTResult, STTError>, Never>?
  private var audioDuration: TimeInterval = 0
  private var finishedAt: Date?

  public init(modelID: String, modelVersion: String, language: LanguageTag) {
    self.modelID = modelID
    self.modelVersion = modelVersion
    self.language = language
    (partials, partialsContinuation) = AsyncStream<String>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
  }

  public func addAudio(duration: TimeInterval) {
    lock.withLock { audioDuration += duration }
  }

  /// One recognizer callback.
  ///
  /// - Parameter segmentConfidences: zero means "none"; partial results have
  ///   none.
  public func receive(
    _ text: String, segmentConfidences: [Double], endsStretch: Bool, isFinal: Bool
  ) {
    let resumed:
      (
        CheckedContinuation<Result<STTResult, STTError>, Never>,
        Result<STTResult, STTError>
      )? = lock.withLock {
        guard outcome == nil else { return nil }
        // The final result may repeat the stretch just committed, or be empty.
        let isRepeat = current.isEmpty && committed.last == text
        if !isRepeat, !text.isEmpty {
          current = text
          currentConfidences = segmentConfidences.filter { $0 > 0 }
        }
        if endsStretch { commit() }
        partialsContinuation.yield(joined)
        return isFinal ? settle(.success(result)) : nil
      }
    resumed.map { $0.0.resume(returning: $0.1) }
  }

  /// The recognizer failed. Text already heard is kept when it says it heard no
  /// more speech.
  public func fail(_ error: STTError) {
    let resumed:
      (
        CheckedContinuation<Result<STTResult, STTError>, Never>,
        Result<STTResult, STTError>
      )? = lock.withLock {
        guard outcome == nil else { return nil }
        if error == .noSpeech, !joined.isEmpty {
          commit()
          return settle(.success(result))
        }
        return settle(.failure(error))
      }
    resumed.map { $0.0.resume(returning: $0.1) }
  }

  /// Waits for the outcome. `endAudio` runs first. Cancelling the task or
  /// passing `timeout` ends the wait.
  public func finish(
    timeout: Duration, endAudio: @Sendable () -> Void
  ) async throws(STTError) -> STTResult {
    lock.withLock { finishedAt = Date() }
    endAudio()
    let timer = Task { [weak self] in
      try? await Task.sleep(for: timeout)
      if !Task.isCancelled { self?.fail(.timedOut) }
    }
    let settled = await withTaskCancellationHandler {
      await withCheckedContinuation { continuation in
        let ready: Result<STTResult, STTError>? = lock.withLock {
          if let outcome { return outcome }
          // Only one caller may wait.
          if waiter != nil { return .failure(.transcriptionFailed) }
          waiter = continuation
          return nil
        }
        if let ready { continuation.resume(returning: ready) }
      }
    } onCancel: {
      fail(.cancelled)
    }
    timer.cancel()
    return try settled.get()
  }

  // MARK: Under the lock

  private var joined: String {
    (committed + [current]).filter { !$0.isEmpty }.joined(separator: " ")
  }

  private func commit() {
    guard !current.isEmpty else { return }
    committed.append(current)
    confidences += currentConfidences
    current = ""
    currentConfidences = []
  }

  private var result: STTResult {
    let text = joined.trimmingCharacters(in: .whitespacesAndNewlines)
    let all = confidences + currentConfidences
    return STTResult(
      transcript: text,
      modelID: modelID,
      modelVersion: modelVersion,
      language: language,
      confidence: all.isEmpty
        ? nil : STTConfidence(value: all.reduce(0, +) / Double(all.count), source: .model),
      audioDuration: audioDuration,
      processingDuration: finishedAt.map { Date().timeIntervalSince($0) } ?? 0)
  }

  private func settle(_ value: Result<STTResult, STTError>) -> (
    CheckedContinuation<Result<STTResult, STTError>, Never>, Result<STTResult, STTError>
  )? {
    var value = value
    if case .success(let result) = value, result.transcript.isEmpty {
      value = .failure(.noSpeech)
    }
    outcome = value
    partialsContinuation.finish()
    guard let waiter else { return nil }
    self.waiter = nil
    return (waiter, value)
  }
}
