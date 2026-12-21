import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

private let modelMetadata = LLMModelMetadata(
  id: "qwen3-1.7b-4bit",
  displayName: "Qwen3 1.7B",
  version: "2026-01"
)

private func collectEvents(_ stream: AsyncStream<LLMStreamEvent>) async -> [LLMStreamEvent] {
  var events: [LLMStreamEvent] = []
  for await event in stream {
    events.append(event)
  }
  return events
}

private func streamEvents(
  from service: FakeLLMService,
  prompt: String = "Oi",
  config: LLMGenerationConfig = LLMGenerationConfig()
) async -> [LLMStreamEvent] {
  let stream = await service.stream(prompt: prompt, config: config)
  return await collectEvents(stream)
}

private func completion(
  tokenCount: Int,
  metadata: LLMModelMetadata? = modelMetadata
) -> LLMStreamEvent {
  .completed(
    LLMCompletionMetadata(
      modelMetadata: metadata,
      tokenCount: tokenCount,
      finishReason: .stop
    ))
}

private func tokenTexts(_ events: [LLMStreamEvent]) -> [String] {
  events.compactMap { event in
    guard case .token(let token) = event else {
      return nil
    }
    return token.text
  }
}

@Suite("FakeLLMService deterministic scripting (V4-T07)")
struct FakeLLMServiceScriptingTests {
  @Test func tokenScriptsStreamInOrderWithIndexesAndCompletion() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(.tokens(["Olá", ", ", "mundo"]))

    let events = await streamEvents(from: service)

    #expect(
      events == [
        .token(LLMToken(text: "Olá", index: 0)),
        .token(LLMToken(text: ", ", index: 1)),
        .token(LLMToken(text: "mundo", index: 2)),
        completion(tokenCount: 3),
      ])
    #expect(await service.pendingResponseCount == 0)
  }

  @Test func delayedScriptEmitsSameEventsAsImmediateTokens() async {
    let delayed = FakeLLMService(modelMetadata: modelMetadata)
    await delayed.enqueue(.delayedTokens(["a", "b", "c"], delay: .zero))
    let immediate = FakeLLMService(modelMetadata: modelMetadata)
    await immediate.enqueue(.tokens(["a", "b", "c"]))

    let delayedEvents = await streamEvents(from: delayed)
    let immediateEvents = await streamEvents(from: immediate)

    #expect(delayedEvents == immediateEvents)
  }

  @Test func midStreamFailureStopsLaterTokens() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(
      .script([
        .token("first"),
        .failure(.generationFailed),
        .token("never"),
      ]))

    let events = await streamEvents(from: service)

    #expect(
      events == [
        .token(LLMToken(text: "first", index: 0)),
        .failed(.generationFailed),
      ])
  }

  @Test func timeoutScenarioEndsWithTimedOutAfterTokens() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(
      .script([
        .token("I need"),
        .delay(.zero),
        .failure(.timedOut),
      ]))

    let events = await streamEvents(from: service)

    #expect(
      events == [
        .token(LLMToken(text: "I need", index: 0)),
        .failed(.timedOut),
      ])
  }

  @Test func rawMalformedAndPartialOutputIsStreamedVerbatim() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    let raw = "{\"candidates\": [\"one\", {\"broken\": "
    await service.enqueueRawOutput(raw)

    let events = await streamEvents(from: service)

    #expect(
      events == [
        .token(LLMToken(text: raw, index: 0)),
        completion(tokenCount: 1),
      ])
  }

  @Test func cancelEndsDelayedScriptWithCancelledAndNoStaleToken() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(
      .script([
        .token("first"),
        .delay(.seconds(60)),
        .token("stale"),
      ]))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    #expect(await iterator.next() == .token(LLMToken(text: "first", index: 0)))
    await service.cancel()
    #expect(await iterator.next() == .failed(.cancelled))
    #expect(await iterator.next() == nil)
    #expect(await service.cancelCount == 1)
  }

  @Test func cancelEndsTokensThenHangWithoutCompletion() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(.tokensThenHang(["partial"]))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    #expect(await iterator.next() == .token(LLMToken(text: "partial", index: 0)))
    await service.cancel()
    #expect(await iterator.next() == .failed(.cancelled))
    #expect(await iterator.next() == nil)
  }

  @Test func callerCancellationStopsActiveScriptWithoutStaleToken() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(
      .script([
        .token("first"),
        .delay(.seconds(60)),
        .token("stale"),
      ]))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    let collector = EventCollector()
    let consumer = Task {
      for await event in stream {
        await collector.append(event)
      }
    }

    var spins = 0
    while await collector.snapshot().isEmpty && spins < 1_000 {
      spins += 1
      await Task.yield()
    }
    let first = await collector.snapshot()
    #expect(first == [.token(LLMToken(text: "first", index: 0))])

    consumer.cancel()
    await consumer.value

    #expect(await collector.snapshot() == first)
  }

  @Test func unloadCancelsActiveScriptAndClearsModel() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(
      .script([
        .token("first"),
        .delay(.seconds(60)),
      ]))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    #expect(await iterator.next() == .token(LLMToken(text: "first", index: 0)))
    await service.unload()
    #expect(await iterator.next() == .failed(.cancelled))
    #expect(await service.modelMetadata == nil)
    #expect(await service.unloadCount == 1)
  }

  @Test func resetClearsScriptsAndObservations() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(.tokens(["x"]))
    _ = await streamEvents(from: service)
    await service.cancel()

    await service.reset()

    #expect(await service.pendingResponseCount == 0)
    #expect(await service.generationRequests.isEmpty)
    #expect(await service.cancelCount == 0)
    #expect(await service.modelMetadata == nil)
  }

  @Test func invalidPromptOrConfigDoesNotConsumeScript() async {
    let service = FakeLLMService(modelMetadata: modelMetadata)
    await service.enqueue(.tokens(["x"]))

    let badPrompt = await streamEvents(from: service, prompt: " \n")
    let badConfig = await streamEvents(
      from: service, config: LLMGenerationConfig(topP: 2))

    #expect(badPrompt == [.failed(.emptyPrompt)])
    #expect(badConfig == [.failed(.invalidConfiguration)])
    #expect(await service.pendingResponseCount == 1)
    #expect(await service.generationRequests.isEmpty)
  }

  @Test func scriptedScenarioIsDeterministicAcrossRunsAndInstances() async {
    let first = await runDeterminismScenario()
    let second = await runDeterminismScenario()

    #expect(first == second)
    #expect(first.tokenTexts == [["a", "b"], ["c"], ["d", "e"]])
    #expect(
      first.terminalEvents == [
        completion(tokenCount: 2),
        .failed(.timedOut),
        completion(tokenCount: 2),
      ])
    #expect(first.pending == 0)
  }
}

private struct LLMRunResult: Equatable {
  let tokenTexts: [[String]]
  let terminalEvents: [LLMStreamEvent]
  let pending: Int
}

private actor EventCollector {
  private var events: [LLMStreamEvent] = []

  func append(_ event: LLMStreamEvent) {
    events.append(event)
  }

  func snapshot() -> [LLMStreamEvent] {
    events
  }
}

private func runDeterminismScenario() async -> LLMRunResult {
  let service = FakeLLMService(modelMetadata: modelMetadata)
  await service.enqueue([
    .tokens(["a", "b"]),
    .script([.token("c"), .delay(.zero), .failure(.timedOut)]),
    .delayedTokens(["d", "e"], delay: .zero),
  ])
  var textsPerCall: [[String]] = []
  var terminalEvents: [LLMStreamEvent] = []
  for _ in 0..<3 {
    let events = await streamEvents(from: service)
    textsPerCall.append(tokenTexts(events))
    terminalEvents.append(events.last ?? .failed(.generationFailed))
  }
  return LLMRunResult(
    tokenTexts: textsPerCall,
    terminalEvents: terminalEvents,
    pending: await service.pendingResponseCount
  )
}
