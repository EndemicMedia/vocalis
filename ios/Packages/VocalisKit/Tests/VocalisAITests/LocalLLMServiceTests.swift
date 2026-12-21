import Foundation
import Testing
import VocalisAI
import VocalisContracts

/// Asserts `operation` throws `expected` and records an issue otherwise.
private func expectLLMError<T>(
  _ expected: LLMError,
  _ operation: () async throws -> T
) async {
  do {
    _ = try await operation()
    Issue.record("expected \(expected), but the call succeeded")
  } catch let error as LLMError {
    #expect(error == expected)
  } catch {
    Issue.record("expected \(expected), got \(error)")
  }
}

/// Drains `stream` into an array.
private func collect(_ stream: AsyncStream<LLMStreamEvent>) async -> [LLMStreamEvent] {
  var events: [LLMStreamEvent] = []
  for await event in stream {
    events.append(event)
  }
  return events
}

/// Drains `stream`, giving up after `timeout` so an orphaned stream fails an
/// assertion instead of hanging the test.
private func collectWithTimeout(
  _ stream: AsyncStream<LLMStreamEvent>,
  timeout: Duration = .seconds(1)
) async -> [LLMStreamEvent] {
  await withTaskGroup(of: [LLMStreamEvent].self) { group in
    group.addTask { await collect(stream) }
    group.addTask {
      try? await Task.sleep(for: timeout)
      return []
    }
    let events = await group.next() ?? []
    group.cancelAll()
    for await _ in group {}
    return events
  }
}

extension LLMStreamEvent {
  /// Whether this event ends a stream.
  fileprivate var isTerminal: Bool {
    switch self {
    case .token:
      false
    case .completed, .failed:
      true
    }
  }
}

/// Polls `condition` while yielding, so a test can wait for another task
/// without sleeping or depending on wall-clock time.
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

@Suite("LocalLLMService adapter")
struct LocalLLMServiceTests {
  private func makeService() async throws -> (LocalLLMService, DeterministicStubRuntime) {
    let runtime = DeterministicStubRuntime()
    let service = LocalLLMService(runtime: runtime)
    try await service.load(LLMTestFixtures.descriptor)
    return (service, runtime)
  }

  @Test func streamsTokensInOrderThenCompletes() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.chunks(["Olá", ", tudo", " bem?"]))
    let config = LLMGenerationConfig(maxTokens: 8)

    let events = await collect(await service.stream(prompt: "Oi", config: config))

    #expect(
      events == [
        .token(LLMToken(text: "Olá", index: 0)),
        .token(LLMToken(text: ", tudo", index: 1)),
        .token(LLMToken(text: " bem?", index: 2)),
        .completed(
          LLMCompletionMetadata(
            modelMetadata: LLMTestFixtures.metadata,
            tokenCount: 3,
            finishReason: .stop
          )),
      ])
    let request = await runtime.generationRequests.first
    #expect(request?.prompt == "Oi")
    #expect(request?.config == config)
  }

  @Test func skipsEmptyChunks() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.chunks(["", "Oi", ""]))

    let events = await collect(await service.stream(prompt: "Oi", config: LLMGenerationConfig()))

    #expect(
      events == [
        .token(LLMToken(text: "Oi", index: 0)),
        .completed(
          LLMCompletionMetadata(
            modelMetadata: LLMTestFixtures.metadata,
            tokenCount: 1,
            finishReason: .stop
          )),
      ])
  }

  @Test func streamWithoutLoadedModelFailsWithoutTouchingRuntime() async {
    let runtime = DeterministicStubRuntime()
    let service = LocalLLMService(runtime: runtime)

    let events = await collect(await service.stream(prompt: "Oi", config: LLMGenerationConfig()))

    #expect(events == [.failed(.modelNotLoaded)])
    #expect(await runtime.generationRequests.isEmpty)
  }

  @Test func invalidPromptAndConfigFailBeforeRuntime() async throws {
    let (service, runtime) = try await makeService()

    let emptyPrompt = await collect(
      await service.stream(prompt: " \n\t ", config: LLMGenerationConfig()))
    #expect(emptyPrompt == [.failed(.emptyPrompt)])

    let badConfig = await collect(
      await service.stream(prompt: "Oi", config: LLMGenerationConfig(topP: 2)))
    #expect(badConfig == [.failed(.invalidConfiguration)])

    #expect(await runtime.generationRequests.isEmpty)
  }

  @Test func runtimeFailureMapsToGenerationFailed() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.failure(.generationFailed))

    let events = await collect(await service.stream(prompt: "Oi", config: LLMGenerationConfig()))

    #expect(events == [.failed(.generationFailed)])
  }

  @Test func runtimeCancellationMapsToCancelled() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.failure(.cancelled))

    let events = await collect(await service.stream(prompt: "Oi", config: LLMGenerationConfig()))

    #expect(events == [.failed(.cancelled)])
  }

  @Test func outputBudgetExhaustionCompletesWithLength() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.chunksThenFailure(["Oi"], .outputBudgetExhausted))

    let events = await collect(await service.stream(prompt: "Oi", config: LLMGenerationConfig()))

    #expect(
      events == [
        .token(LLMToken(text: "Oi", index: 0)),
        .completed(
          LLMCompletionMetadata(
            modelMetadata: LLMTestFixtures.metadata,
            tokenCount: 1,
            finishReason: .length
          )),
      ])
  }

  @Test func loadMapsRuntimeErrorsAndLeavesModelUnloaded() async {
    let runtime = DeterministicStubRuntime()
    let service = LocalLLMService(runtime: runtime)

    await runtime.enqueueLoadFailure(.modelUnavailable)
    await expectLLMError(.modelUnavailable(modelID: LLMTestFixtures.metadata.id)) {
      try await service.load(LLMTestFixtures.descriptor)
    }
    #expect(await service.modelMetadata == nil)

    await runtime.enqueueLoadFailure(.modelLoadFailed)
    await expectLLMError(.modelLoadFailed(modelID: LLMTestFixtures.metadata.id)) {
      try await service.load(LLMTestFixtures.descriptor)
    }
    #expect(await service.modelMetadata == nil)
    #expect(await runtime.loadRequests.isEmpty)
  }

  @Test func loadRecordsMetadataAndUnloadClearsIt() async throws {
    let (service, runtime) = try await makeService()

    #expect(await service.modelMetadata == LLMTestFixtures.metadata)
    #expect(await runtime.loadRequests == [LLMTestFixtures.descriptor])

    await service.unload()
    #expect(await service.modelMetadata == nil)
    #expect(await runtime.unloadCount == 1)
    #expect(await runtime.loadedModel == nil)
  }

  @Test func cancelEndsHungStreamWithoutStaleToken() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.hang)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    await service.cancel()
    let cancelled = await iterator.next()
    let afterCancel = await iterator.next()

    #expect(cancelled == .failed(.cancelled))
    #expect(afterCancel == nil)
    #expect(await runtime.cancelCount == 1)
  }

  @Test func cancelAfterTokensDropsRemainingGeneration() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.chunksThenHang(["Olá", " mundo"]))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    let first = await iterator.next()
    let second = await iterator.next()
    #expect(first == .token(LLMToken(text: "Olá", index: 0)))
    #expect(second == .token(LLMToken(text: " mundo", index: 1)))

    await service.cancel()
    let cancelled = await iterator.next()
    let afterCancel = await iterator.next()
    #expect(cancelled == .failed(.cancelled))
    #expect(afterCancel == nil)
  }

  @Test func cancellingConsumerStopsGeneration() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.hang)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())

    let consumer = Task { () -> [LLMStreamEvent] in
      var events: [LLMStreamEvent] = []
      for await event in stream {
        events.append(event)
      }
      return events
    }
    let started = await waitUntil {
      let requests = await runtime.generationRequests
      return requests.count == 1
    }
    #expect(started)

    consumer.cancel()
    let events = await consumer.value
    #expect(events.isEmpty)
    let runtimeCancelled = await waitUntil {
      let count = await runtime.cancelCount
      return count == 1
    }
    #expect(runtimeCancelled)
  }

  @Test func timeoutEndsHungStream() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.hang)
    let stream = await service.stream(
      prompt: "Oi",
      config: LLMGenerationConfig(timeout: .milliseconds(50))
    )
    var iterator = stream.makeAsyncIterator()

    let event = await iterator.next()
    let afterTimeout = await iterator.next()

    #expect(event == .failed(.timedOut))
    #expect(afterTimeout == nil)
  }

  @Test func startingNewGenerationCancelsPrevious() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.hang)
    let first = await service.stream(prompt: "Primeiro", config: LLMGenerationConfig())
    var firstIterator = first.makeAsyncIterator()

    let second = await service.stream(prompt: "Segundo", config: LLMGenerationConfig())

    let firstEvent = await firstIterator.next()
    #expect(firstEvent == .failed(.cancelled))
    let secondEvents = await collect(second)
    #expect(
      secondEvents == [
        .completed(
          LLMCompletionMetadata(
            modelMetadata: LLMTestFixtures.metadata,
            tokenCount: 0,
            finishReason: .stop
          ))
      ])
  }

  @Test func concurrentStreamCallsEachReceiveOneTerminalEvent() async throws {
    let runtime = DeterministicStubRuntime()
    let service = LocalLLMService(runtime: runtime)
    try await service.load(LLMTestFixtures.descriptor)
    await runtime.enqueue(.hang)
    _ = await service.stream(prompt: "Antigo", config: LLMGenerationConfig())

    // Gate cancellation so both callers can be in flight at once: without
    // serialization the second overwrites the first generation and the first
    // stream never gets a terminal event.
    await runtime.holdCancellation()
    async let firstStream = service.stream(prompt: "Primeiro", config: LLMGenerationConfig())
    async let secondStream = service.stream(prompt: "Segundo", config: LLMGenerationConfig())

    let gated = await waitUntil {
      let count = await runtime.cancelCount
      return count >= 1
    }
    #expect(gated)
    for _ in 0..<100 {
      await Task.yield()
    }
    await runtime.releaseCancellation()

    let firstEvents = await collectWithTimeout(await firstStream)
    let secondEvents = await collectWithTimeout(await secondStream)

    #expect(firstEvents.filter(\.isTerminal).count == 1)
    #expect(secondEvents.filter(\.isTerminal).count == 1)
  }

  @Test func cancelWithoutActiveGenerationIsAllowed() async throws {
    let (service, runtime) = try await makeService()

    await service.cancel()

    #expect(await runtime.cancelCount == 0)
    #expect(await service.modelMetadata == LLMTestFixtures.metadata)
  }

  @Test func unloadCancelsHungStreamAndClearsModel() async throws {
    let (service, runtime) = try await makeService()
    await runtime.enqueue(.hang)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    await service.unload()
    let cancelled = await iterator.next()
    let afterUnload = await iterator.next()

    #expect(cancelled == .failed(.cancelled))
    #expect(afterUnload == nil)
    #expect(await service.modelMetadata == nil)
    #expect(await runtime.unloadCount == 1)
  }
}
