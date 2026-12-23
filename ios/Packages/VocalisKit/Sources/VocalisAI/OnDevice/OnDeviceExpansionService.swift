import VocalisContracts

/// The ``ExpansionService`` of the app: ``LocalExpansionService`` (prompt,
/// parser, rule guardrails, ranking) over the on-device system model. Reports
/// ``ExpansionError/modelUnavailable`` when the model cannot serve the request's
/// language.
public struct OnDeviceExpansionService: ExpansionService {
  public var origin: ServiceOrigin { .live }

  private let generator: any OnDeviceTextGenerating
  private let base: LocalExpansionService

  public init(
    generator: any OnDeviceTextGenerating,
    configuration: LocalExpansionService.Configuration = OnDeviceExpansionService.defaultConfiguration
  ) {
    self.generator = generator
    base = LocalExpansionService(
      llm: OnDeviceLLMService(generator: generator), configuration: configuration)
  }

  /// Three candidates in JSON need more room than the contract's default.
  public static let defaultConfiguration = LocalExpansionService.Configuration(
    generationConfig: LLMGenerationConfig(
      maxTokens: 512, timeout: LocalExpansionService.Configuration.defaultTimeout))

  public func expand(_ request: ExpansionRequest) async throws(ExpansionError) -> ExpansionResult {
    try request.validate()
    guard generator.availability(for: request.language).isAvailable else {
      throw .modelUnavailable
    }
    return try await base.expand(request)
  }

  public func cancel() async {
    await base.cancel()
  }
}
