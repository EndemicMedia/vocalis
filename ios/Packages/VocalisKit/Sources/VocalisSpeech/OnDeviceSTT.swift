import Foundation
import VocalisContracts

/// ``STTService`` over a streaming on-device recognizer: the batch form of it.
public actor StreamingSTTService: STTService {
  public nonisolated var origin: ServiceOrigin { .live }
  public nonisolated let model: STTModelDescriptor
  private let recognizer: any StreamingSpeechRecognizer
  private var sessions: [Int: any RecognitionSession] = [:]
  private var nextID = 0

  public init(recognizer: any StreamingSpeechRecognizer, model: STTModelDescriptor) {
    self.recognizer = recognizer
    self.model = model
  }

  /// Nothing to load; fails when no MVP language can run on this iPad.
  public func load() async throws(STTError) {
    guard model.languages.contains(where: { recognizer.availability(for: $0) == .available })
    else { throw .modelUnavailable(modelID: model.id) }
  }

  public func transcribe(_ audio: PCMAudio, language: LanguageTag) async throws(STTError)
    -> STTResult
  {
    guard !Task.isCancelled else { throw .cancelled }
    guard !audio.samples.isEmpty else { throw .noSpeech }
    let session = try recognizer.makeSession(language: language)
    nextID += 1
    let id = nextID
    sessions[id] = session
    defer { sessions[id] = nil }
    session.append(AudioFrame(samples: audio.samples, time: 0))
    return try await session.finish()
  }

  public func cancel() async {
    for session in sessions.values { session.cancel() }
  }

  public func unload() async {
    await cancel()
  }
}

/// A router with one model. There is no second model and no server.
public actor SingleModelSTTRouter: STTRouter {
  public nonisolated var origin: ServiceOrigin { .live }
  private let service: any STTService

  public init(service: any STTService) {
    self.service = service
  }

  public func transcribe(_ request: STTRequest) async throws(STTError) -> STTResult {
    guard !request.excludedModelIDs.contains(service.model.id) else { throw .noUsableModel }
    do {
      return try await service.transcribe(request.audio, language: request.language)
    } catch {
      switch error {
      case .modelUnavailable, .modelLoadFailed, .unsupportedLanguage: throw .noUsableModel
      default: throw error
      }
    }
  }

  public func cancel() async {
    await service.cancel()
  }
}
