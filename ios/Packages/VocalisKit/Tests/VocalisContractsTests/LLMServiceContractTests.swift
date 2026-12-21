import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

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

@Suite("LLM contract values")
struct LLMValueTests {
  @Test func descriptorExposesMetadataLanguagesAndMemory() {
    let descriptor = V4Fixtures.modelDescriptor
    #expect(descriptor.id == V4Fixtures.modelMetadata.id)
    #expect(descriptor.metadata == V4Fixtures.modelMetadata)
    #expect(descriptor.languages == [.english, .brazilianPortuguese])
    #expect(descriptor.estimatedMemoryBytes == 1_200_000_000)
    #expect(V4Fixtures.modelMetadata.quantization == "4-bit")
    #expect(V4Fixtures.modelMetadata.contextWindowTokens == 4_096)
  }

  @Test func defaultConfigIsValidAndInRange() throws {
    let config = LLMGenerationConfig()
    #expect(config.maxTokens == LLMGenerationConfig.defaultMaxTokens)
    #expect(config.stopSequences.isEmpty)
    #expect(config.timeout == nil)
    try config.validate()
    try LLMGenerationConfig(
      maxTokens: 1, temperature: 0, topP: 0, stopSequences: ["\n"], timeout: .seconds(1)
    ).validate()
    try LLMGenerationConfig(maxTokens: 4_096, temperature: 2, topP: 1).validate()
  }

  @Test(arguments: [
    LLMGenerationConfig(maxTokens: 0),
    LLMGenerationConfig(maxTokens: -1),
    LLMGenerationConfig(maxTokens: 4_097),
    LLMGenerationConfig(temperature: -0.1),
    LLMGenerationConfig(temperature: 2.1),
    LLMGenerationConfig(temperature: .nan),
    LLMGenerationConfig(temperature: .infinity),
    LLMGenerationConfig(topP: -0.1),
    LLMGenerationConfig(topP: 1.1),
    LLMGenerationConfig(topP: .nan),
    LLMGenerationConfig(stopSequences: [""]),
    LLMGenerationConfig(stopSequences: [String(repeating: "a", count: 65)]),
    LLMGenerationConfig(stopSequences: Array(repeating: "\n", count: 9)),
    LLMGenerationConfig(timeout: .zero),
    LLMGenerationConfig(timeout: .seconds(-1)),
  ])
  func invalidConfigsThrowInvalidConfiguration(config: LLMGenerationConfig) {
    #expect(throws: LLMError.invalidConfiguration) {
      try config.validate()
    }
  }

  @Test func promptValidationAcceptsBoundsAndRejectsEmptyOrLong() throws {
    try LLMInputLimits.validatePrompt("Oi")
    try LLMInputLimits.validatePrompt(" \nOi ")
    try LLMInputLimits.validatePrompt(String(repeating: "a", count: 12_000))
    #expect(throws: LLMError.emptyPrompt) {
      try LLMInputLimits.validatePrompt(" \n\t ")
    }
    #expect(throws: LLMError.promptTooLong(limit: 12_000)) {
      try LLMInputLimits.validatePrompt(String(repeating: "a", count: 12_001))
    }
  }

  @Test func tokenAndCompletionMetadataKeepValues() {
    let token = LLMToken(text: "Olá", index: 3)
    #expect(token.text == "Olá")
    #expect(token.index == 3)
    let completion = LLMCompletionMetadata(
      modelMetadata: V4Fixtures.modelMetadata, tokenCount: 4, finishReason: .length)
    #expect(completion.tokenCount == 4)
    #expect(completion.finishReason == .length)
    #expect(LLMFinishReason.allCases == [.stop, .length, .cancelled, .failed])
  }

  @Test func errorCodesAreStableUniqueAndContentFree() {
    let errors: [(LLMError, String)] = [
      (.modelNotLoaded, "model-not-loaded"),
      (.modelUnavailable(modelID: "m"), "model-unavailable"),
      (.modelLoadFailed(modelID: "m"), "model-load-failed"),
      (.emptyPrompt, "empty-prompt"),
      (.promptTooLong(limit: 12_000), "prompt-too-long"),
      (.invalidConfiguration, "invalid-configuration"),
      (.cancelled, "cancelled"),
      (.timedOut, "timed-out"),
      (.generationFailed, "generation-failed"),
    ]
    for (error, code) in errors {
      #expect(error.code == code)
    }
    #expect(Set(errors.map(\.1)).count == errors.count)
  }
}

@Suite("LLMService contract and fake")
struct LLMServiceContractTests {
  @Test func loadStoresMetadataAndUnloadClearsIt() async throws {
    let service = FakeLLMService()
    try await service.load(V4Fixtures.modelDescriptor)
    #expect(await service.modelMetadata == V4Fixtures.modelMetadata)
    #expect(await service.loadRequests == [V4Fixtures.modelDescriptor])

    await service.unload()
    #expect(await service.modelMetadata == nil)
    #expect(await service.unloadCount == 1)
  }

  @Test func scriptedLoadFailureLeavesModelUnloaded() async {
    let service = FakeLLMService()
    await service.enqueueLoadFailure(.modelLoadFailed(modelID: "qwen3-1.7b-4bit"))
    await expectLLMError(.modelLoadFailed(modelID: "qwen3-1.7b-4bit")) {
      try await service.load(V4Fixtures.modelDescriptor)
    }
    #expect(await service.modelMetadata == nil)
    #expect(await service.loadRequests.isEmpty)
  }

  @Test func streamEmitsIndexedTokensThenCompletion() async throws {
    let service = FakeLLMService()
    try await service.load(V4Fixtures.modelDescriptor)
    await service.enqueue(.tokens(["Olá", ", tudo", " bem?"]))
    let config = LLMGenerationConfig(maxTokens: 8)

    let stream = await service.stream(prompt: "Oi", config: config)
    var events: [LLMStreamEvent] = []
    for await event in stream {
      events.append(event)
    }

    #expect(
      events == [
        .token(LLMToken(text: "Olá", index: 0)),
        .token(LLMToken(text: ", tudo", index: 1)),
        .token(LLMToken(text: " bem?", index: 2)),
        .completed(
          LLMCompletionMetadata(
            modelMetadata: V4Fixtures.modelMetadata, tokenCount: 3, finishReason: .stop)),
      ])
    let request = await service.generationRequests.first
    #expect(request?.prompt == "Oi")
    #expect(request?.config == config)
  }

  @Test func emptyScriptCompletesWithoutTokens() async {
    let service = FakeLLMService(modelMetadata: V4Fixtures.modelMetadata)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var events: [LLMStreamEvent] = []
    for await event in stream {
      events.append(event)
    }
    #expect(
      events == [
        .completed(
          LLMCompletionMetadata(
            modelMetadata: V4Fixtures.modelMetadata, tokenCount: 0, finishReason: .stop))
      ])
  }

  @Test func streamWithoutLoadedModelFails() async {
    let service = FakeLLMService()
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var events: [LLMStreamEvent] = []
    for await event in stream {
      events.append(event)
    }
    #expect(events == [.failed(.modelNotLoaded)])
  }

  @Test func invalidPromptOrConfigFailsBeforeGenerationStarts() async {
    let service = FakeLLMService(modelMetadata: V4Fixtures.modelMetadata)
    let emptyPrompt = await service.stream(prompt: " \n", config: LLMGenerationConfig())
    var events: [LLMStreamEvent] = []
    for await event in emptyPrompt {
      events.append(event)
    }
    #expect(events == [.failed(.emptyPrompt)])

    let badConfig = await service.stream(
      prompt: "Oi", config: LLMGenerationConfig(topP: 2))
    var configEvents: [LLMStreamEvent] = []
    for await event in badConfig {
      configEvents.append(event)
    }
    #expect(configEvents == [.failed(.invalidConfiguration)])
    #expect(await service.generationRequests.isEmpty)
  }

  @Test func scriptedFailureEndsStream() async {
    let service = FakeLLMService(modelMetadata: V4Fixtures.modelMetadata)
    await service.enqueue(.failure(.timedOut))
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var events: [LLMStreamEvent] = []
    for await event in stream {
      events.append(event)
    }
    #expect(events == [.failed(.timedOut)])
  }

  @Test func cancelEndsHungStreamWithCancelledAndNoStaleToken() async {
    let service = FakeLLMService(modelMetadata: V4Fixtures.modelMetadata)
    await service.enqueue(.hang)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    await service.cancel()
    let cancelled = await iterator.next()
    let afterCancel = await iterator.next()
    #expect(cancelled == .failed(.cancelled))
    #expect(afterCancel == nil)
    #expect(await service.cancelCount == 1)
  }

  @Test func unloadCancelsHungStreamAndClearsModel() async {
    let service = FakeLLMService(modelMetadata: V4Fixtures.modelMetadata)
    await service.enqueue(.hang)
    let stream = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    var iterator = stream.makeAsyncIterator()

    await service.unload()
    let cancelled = await iterator.next()
    let afterUnload = await iterator.next()
    #expect(cancelled == .failed(.cancelled))
    #expect(afterUnload == nil)
    #expect(await service.modelMetadata == nil)
  }

  @Test func resetReturnsFakeToFreshState() async throws {
    let service = FakeLLMService()
    try await service.load(V4Fixtures.modelDescriptor)
    await service.enqueue(.tokens(["x"]))
    _ = await service.stream(prompt: "Oi", config: LLMGenerationConfig())
    await service.cancel()

    await service.reset()
    #expect(await service.modelMetadata == nil)
    #expect(await service.loadRequests.isEmpty)
    #expect(await service.generationRequests.isEmpty)
    #expect(await service.cancelCount == 0)
    #expect(await service.unloadCount == 0)
  }
}
