/// Base protocol for every service injected through ``AppEnvironment``.
///
/// `Services/` holds the service protocols. Contract freeze tickets add one
/// protocol per service here, for example `PhraseRepository` (V2-T01),
/// `TTSService`, `TTSVoiceCatalog` and `HistoryRecording` (V3-T01) and
/// `LLMService` (V4-T01). Each one refines `AppService` and gets a fake in
/// `VocalisTestSupport`. Protocols here use only the standard library and
/// Foundation types, never MLX, Core ML, AVFoundation or SwiftData types.
public protocol AppService: Sendable {
  /// Whether this instance is a real implementation or a fake.
  var origin: ServiceOrigin { get }
}

/// Where a service implementation comes from.
public enum ServiceOrigin: String, Sendable, CaseIterable {
  /// Real implementation from a VocalisKit service target.
  case live

  /// Deterministic fake or placeholder with no model, network or microphone
  /// access.
  case fake
}
