import VocalisContracts

/// The on-device services the app composes, in one place.
public struct OnDeviceAssistant: Sendable {
  public let expansion: OnDeviceExpansionService
  /// Reading, partner summaries and availability.
  public let reader: OnDeviceConversationReader
  /// The second look at a rewrite, for Quick and Live.
  public let faithfulnessJudge: OnDeviceFaithfulnessJudge

  public init(generator: any OnDeviceTextGenerating) {
    expansion = OnDeviceExpansionService(generator: generator)
    reader = OnDeviceConversationReader(generator: generator)
    faithfulnessJudge = OnDeviceFaithfulnessJudge(generator: generator)
  }

  /// The system model on iOS 26 or later; otherwise every service reports
  /// unavailable.
  public static func system() -> OnDeviceAssistant {
    #if canImport(FoundationModels)
      if #available(iOS 26.0, macOS 26.0, *) {
        return OnDeviceAssistant(generator: FoundationModelsTextGenerator())
      }
    #endif
    return OnDeviceAssistant(generator: UnavailableTextGenerator())
  }
}
