import Foundation
import Testing
import VocalisAI
import VocalisContracts
import VocalisTestSupport

/// Outcome of awaiting an expansion call with a time limit.
private enum ExpansionCallOutcome: Sendable {
  case result(ExpansionResult)
  case failure(ExpansionError)
  case timedOut
}

/// Asserts `operation` throws `expected` and records an issue otherwise.
private func expectExpansionError<T>(
  _ expected: ExpansionError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as ExpansionError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

/// Polls `condition` while yielding, so a test waits without wall-clock time.
private func waitUntil(
  _ condition: () async -> Bool,
  iterations: Int = 10_000
) async -> Bool {
  for _ in 0..<iterations {
    if await condition() {
      return true
    }
    await Task.yield()
  }
  return false
}

/// Awaits `call`, giving up after `timeout`.
///
/// On timeout the call is cancelled, so a broken cancellation fails the test
/// instead of hanging the suite.
private func awaitOutcome(
  of call: Task<ExpansionResult, any Error>,
  timeout: Duration = .seconds(2)
) async -> ExpansionCallOutcome {
  await withTaskGroup(of: ExpansionCallOutcome.self) { group in
    group.addTask {
      do {
        return .result(try await call.value)
      } catch let error as ExpansionError {
        return .failure(error)
      } catch {
        return .failure(.generationFailed)
      }
    }
    group.addTask {
      try? await Task.sleep(for: timeout)
      return .timedOut
    }
    let outcome = await group.next() ?? .timedOut
    if case .timedOut = outcome {
      call.cancel()
    }
    group.cancelAll()
    for await _ in group {}
    return outcome
  }
}

/// Valid structured output with `texts` as the candidates.
private func candidateJSON(_ texts: [String]) -> String {
  let entries = texts.map { text in
    "{\"text\":\"\(text)\",\"tone\":\"neutral\"}"
  }
  return "{\"candidates\":[\(entries.joined(separator: ","))]}"
}

/// LLM whose model metadata waits for a gate and whose streams stay open.
///
/// A new stream supersedes the active one, like `LocalLLMService`, so a test
/// can prove that a stale call never gets to start one. Everything is
/// signalled explicitly: no sleeps, no wall clock.
private actor GatedMetadataLLM: LLMService {
  /// Always ``ServiceOrigin/fake``.
  nonisolated var origin: ServiceOrigin {
    .fake
  }

  /// Metadata reported once the gate is open.
  let metadata: LLMModelMetadata

  private var isMetadataGateOpen = false
  private var metadataWaiters: [CheckedContinuation<Void, Never>] = []
  private var streamContinuations: [AsyncStream<LLMStreamEvent>.Continuation] = []

  /// Number of ``modelMetadata`` reads, in order.
  private(set) var metadataCallCount = 0

  /// Number of streams created.
  private(set) var streamCount = 0

  /// Creates the fake reporting `metadata`.
  init(metadata: LLMModelMetadata) {
    self.metadata = metadata
  }

  var modelMetadata: LLMModelMetadata? {
    get async {
      metadataCallCount += 1
      if !isMetadataGateOpen {
        await withCheckedContinuation { metadataWaiters.append($0) }
      }
      return metadata
    }
  }

  /// Releases every metadata read waiting on the gate.
  func openMetadataGate() {
    isMetadataGateOpen = true
    let waiters = metadataWaiters
    metadataWaiters.removeAll()
    for waiter in waiters {
      waiter.resume()
    }
  }

  func load(_ model: LLMModelDescriptor) async throws(LLMError) {}

  func unload() async {
    finishStreams(with: .failed(.cancelled))
  }

  func stream(prompt: String, config: LLMGenerationConfig) async -> AsyncStream<LLMStreamEvent> {
    streamCount += 1
    finishStreams(with: .failed(.cancelled))
    let (stream, continuation) = AsyncStream<LLMStreamEvent>.makeStream()
    streamContinuations.append(continuation)
    return stream
  }

  func cancel() async {
    finishStreams(with: .failed(.cancelled))
  }

  /// Completes every active stream with `text` and a normal terminal event.
  func completeStreams(with text: String) {
    let active = streamContinuations
    streamContinuations.removeAll()
    for continuation in active {
      continuation.yield(.token(LLMToken(text: text, index: 0)))
      continuation.yield(
        .completed(
          LLMCompletionMetadata(
            modelMetadata: metadata,
            tokenCount: 1,
            finishReason: .stop
          )))
      continuation.finish()
    }
  }

  /// Ends every active stream with `event`.
  private func finishStreams(with event: LLMStreamEvent) {
    let active = streamContinuations
    streamContinuations.removeAll()
    for continuation in active {
      continuation.yield(event)
      continuation.finish()
    }
  }
}

@Suite("LocalExpansionService orchestration")
struct LocalExpansionServiceTests {
  private let metadata = ExpansionFixtures.modelMetadata

  private func makeLLM(
    modelMetadata: LLMModelMetadata? = ExpansionFixtures.modelMetadata
  ) -> FakeLLMService {
    FakeLLMService(modelMetadata: modelMetadata)
  }

  private func waterRequest(maxCandidates: Int = 3) -> ExpansionRequest {
    ExpansionRequest(
      fragment: "I need water",
      language: .english,
      maxCandidates: maxCandidates
    )
  }

  @Test func happyPathParsesRanksAndAttachesMetadata() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput(
      candidateJSON([
        "I need water, please.",
        "I need some water.",
        "I really need water.",
      ]))
    let service = LocalExpansionService(llm: llm)

    let result = try await service.expand(waterRequest())

    #expect(result.candidates.count == 3)
    #expect(result.modelMetadata == metadata)
    #expect(result.candidates.map(\.rank) == [1, 2, 3])
    #expect(result.candidates.allSatisfy { $0.modelMetadata == metadata })
    #expect(result.candidates.allSatisfy { $0.guardrailStatus?.isAccepted == true })
    #expect(!result.isPartial)
    let recorded = await llm.generationRequests
    #expect(recorded.count == 1)
    #expect(recorded[0].config.timeout == .seconds(10))
    #expect(recorded[0].prompt.contains("I need water"))
  }

  @Test func emptyInputIsANoOp() async {
    let llm = makeLLM()
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.emptyInput) {
      try await service.expand(ExpansionRequest(fragment: " \n\t", language: .english))
    }

    #expect(await llm.generationRequests.isEmpty)
    #expect(!(await service.isExpanding))
  }

  @Test func candidateCountIsCappedAtTheRequestedMaximum() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput(
      candidateJSON([
        "I need water, please.",
        "I need some water.",
        "I really need water.",
      ]))
    let service = LocalExpansionService(llm: llm)

    let result = try await service.expand(waterRequest(maxCandidates: 2))

    #expect(result.candidates.count == 2)
    #expect(result.candidates.map(\.rank) == [1, 2])
  }

  @Test func cancelMidStreamEndsWithCancelledAndNoStaleResult() async {
    let llm = makeLLM()
    await llm.enqueue(.tokensThenHang(["I need"]))
    let service = LocalExpansionService(llm: llm)
    let call = Task {
      try await service.expand(waterRequest())
    }

    #expect(await waitUntil { await !llm.generationRequests.isEmpty })
    await service.cancel()

    switch await awaitOutcome(of: call) {
    case .failure(let error):
      #expect(error == .cancelled)
    case .result:
      Issue.record("a cancelled call must not deliver a result")
    case .timedOut:
      Issue.record("a cancelled call must finish")
    }
    #expect(await llm.cancelCount >= 1)
    #expect(await llm.pendingResponseCount == 0)
    #expect(await llm.unloadCount == 0)
  }

  @Test func newerCallSupersedesAnOlderOneWithoutStaleDelivery() async {
    let llm = makeLLM()
    await llm.enqueue(.hang)
    await llm.enqueueRawOutput(candidateJSON(["I need water, please."]))
    let service = LocalExpansionService(llm: llm)
    let first = Task {
      try await service.expand(waterRequest())
    }
    #expect(await waitUntil { await llm.generationRequests.count == 1 })
    let second = Task {
      try await service.expand(waterRequest())
    }
    #expect(await waitUntil { await llm.generationRequests.count == 2 })

    switch await awaitOutcome(of: first) {
    case .failure(let error):
      #expect(error == .cancelled)
    case .result:
      Issue.record("a superseded call must not deliver a result")
    case .timedOut:
      Issue.record("a superseded call must finish")
    }
    switch await awaitOutcome(of: second) {
    case .result(let result):
      #expect(result.candidates.map(\.text) == ["I need water, please."])
    case .failure(let error):
      Issue.record("the newest call failed: \(error)")
    case .timedOut:
      Issue.record("the newest call must finish")
    }
  }

  @Test func staleCallNeverStartsAStreamAfterSupersession() async {
    let llm = GatedMetadataLLM(metadata: metadata)
    let service = LocalExpansionService(llm: llm)
    let first = Task {
      try await service.expand(waterRequest())
    }
    #expect(await waitUntil { await llm.metadataCallCount == 1 })

    let second = Task {
      try await service.expand(waterRequest())
    }
    // Under the race, the second call created its stream while the first was
    // still resolving metadata. With serialization it cannot.
    _ = await waitUntil { await llm.streamCount == 1 }
    await llm.openMetadataGate()
    // Under the race, the stale call creates a second stream and supersedes
    // the newest one; with the fix it never gets there.
    _ = await waitUntil { await llm.streamCount >= 2 }
    await llm.completeStreams(with: candidateJSON(["I need water, please."]))

    switch await awaitOutcome(of: first) {
    case .failure(let error):
      #expect(error == .cancelled)
    case .result:
      Issue.record("a superseded call must not deliver a result")
    case .timedOut:
      Issue.record("a superseded call must finish")
    }
    switch await awaitOutcome(of: second) {
    case .result(let result):
      #expect(result.candidates.map(\.text) == ["I need water, please."])
    case .failure(let error):
      Issue.record("the newest call failed: \(error)")
    case .timedOut:
      Issue.record("the newest call must finish")
    }
    #expect(await llm.streamCount == 1)
  }

  @Test func cancellingTheCallerTaskStopsTheStream() async {
    let llm = makeLLM()
    await llm.enqueue(.hang)
    let service = LocalExpansionService(llm: llm)
    let call = Task {
      try await service.expand(waterRequest())
    }

    #expect(await waitUntil { await !llm.generationRequests.isEmpty })
    call.cancel()

    switch await awaitOutcome(of: call) {
    case .failure(let error):
      #expect(error == .cancelled)
    case .result:
      Issue.record("a cancelled call must not deliver a result")
    case .timedOut:
      Issue.record("a cancelled call must finish")
    }
    #expect(await llm.cancelCount >= 1)
  }

  @Test func malformedOutputIsRetriedWithTheSameFragment() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput("Sure! Here is your sentence: I need water.")
    await llm.enqueueRawOutput(candidateJSON(["I need water, please."]))
    let service = LocalExpansionService(llm: llm)

    let result = try await service.expand(waterRequest())

    #expect(result.candidates.map(\.text) == ["I need water, please."])
    let recorded = await llm.generationRequests
    #expect(recorded.count == 2)
    #expect(recorded.allSatisfy { $0.prompt.contains("I need water") })
  }

  @Test func malformedOutputIsReportedAfterTheLastAttempt() async {
    let llm = makeLLM()
    await llm.enqueueRawOutput("no structured output")
    await llm.enqueueRawOutput("still no structured output")
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.malformedOutput) {
      try await service.expand(waterRequest())
    }

    #expect(await llm.generationRequests.count == 2)
  }

  @Test func retryCanBeDisabled() async {
    let llm = makeLLM()
    await llm.enqueueRawOutput("no structured output")
    await llm.enqueueRawOutput(candidateJSON(["I need water, please."]))
    let service = LocalExpansionService(
      llm: llm,
      configuration: .init(maximumAttempts: 1))

    await expectExpansionError(.malformedOutput) {
      try await service.expand(waterRequest())
    }

    #expect(await llm.generationRequests.count == 1)
    #expect(await llm.pendingResponseCount == 1)
  }

  @Test func timeoutIsReportedWithoutRetry() async {
    let llm = makeLLM()
    await llm.enqueue(.script([.token("I need"), .failure(.timedOut)]))
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.timedOut) {
      try await service.expand(waterRequest())
    }

    #expect(await llm.generationRequests.count == 1)
  }

  @Test func emptyModelOutputIsNoCandidates() async {
    let llm = makeLLM()
    await llm.enqueue(.tokens([]))
    await llm.enqueue(.tokens([]))
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.noCandidates) {
      try await service.expand(waterRequest())
    }

    #expect(await llm.generationRequests.count == 2)
  }

  @Test func partialOutputKeepsValidCandidatesAndMarksPartial() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput("{\"candidates\": [\"I need a taxi, please.\", {\"broken\": ")
    let service = LocalExpansionService(llm: llm)

    let result = try await service.expand(
      ExpansionRequest(fragment: "I need a taxi", language: .english))

    #expect(result.isPartial)
    #expect(result.candidates.map(\.text) == ["I need a taxi, please."])
  }

  @Test func guardrailRejectionIsNotRetried() async {
    let llm = makeLLM()
    await llm.enqueueRawOutput(candidateJSON(["Book a table for 4."]))
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.guardrailRejected) {
      try await service.expand(
        ExpansionRequest(fragment: "Book a table for Ana", language: .english))
    }

    #expect(await llm.generationRequests.count == 1)
  }

  @Test func rejectedCandidatesAreDroppedButValidOnesAreKept() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput(
      candidateJSON([
        "I have a headache, take 2 pills.",
        "I have a headache.",
      ]))
    let service = LocalExpansionService(llm: llm)

    let result = try await service.expand(
      ExpansionRequest(fragment: "I have a headache", language: .english))

    #expect(result.candidates.map(\.text) == ["I have a headache."])
    #expect(result.candidates.allSatisfy { $0.guardrailStatus?.isAccepted == true })
  }

  @Test func lowRetentionCandidateIsRejected() async {
    let fragment = "I need water and food"
    let candidate = Candidate(text: "I need water.")
    let report = RuleBasedGuardrailPolicy().report(for: candidate, input: fragment)
    #expect(report.verdict.isAccepted)
    #expect(!report.meetsRetentionThreshold)

    let llm = makeLLM()
    await llm.enqueueRawOutput(candidateJSON([candidate.text]))
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.guardrailRejected) {
      try await service.expand(
        ExpansionRequest(fragment: fragment, language: .english))
    }
  }

  @Test func missingModelRoutesToTheUnavailableFallback() async {
    let llm = makeLLM(modelMetadata: nil)
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.modelUnavailable) {
      try await service.expand(waterRequest())
    }

    // The request reaches the adapter, which reports the missing model without
    // generating anything.
    #expect(await llm.generationRequests.count == 1)
  }

  @Test func adapterModelUnavailableIsMapped() async {
    let llm = makeLLM()
    await llm.enqueue(.failure(.modelUnavailable(modelID: "qwen3-1.7b-4bit")))
    let service = LocalExpansionService(llm: llm)

    await expectExpansionError(.modelUnavailable) {
      try await service.expand(waterRequest())
    }

    #expect(await llm.generationRequests.count == 1)
  }

  @Test func repeatedCallsReuseTheSameFragment() async throws {
    let llm = makeLLM()
    await llm.enqueueRawOutput(candidateJSON(["I need water, please."]))
    await llm.enqueueRawOutput(candidateJSON(["I need some water."]))
    let service = LocalExpansionService(llm: llm)
    let request = waterRequest()

    _ = try await service.expand(request)
    let second = try await service.expand(request)

    #expect(request.fragment == "I need water")
    #expect(second.candidates.map(\.text) == ["I need some water."])
    let recorded = await llm.generationRequests
    #expect(recorded.count == 2)
    #expect(recorded.allSatisfy { $0.prompt.contains("I need water") })
  }
}
