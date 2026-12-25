#if DEBUG
  import VocalisContracts

  /// Returns the scripted verdicts in order, then `.unsure(.unavailable)`.
  public actor ScriptedFaithfulnessJudge: FaithfulnessJudging {
    public nonisolated var origin: ServiceOrigin { .fake }
    public nonisolated let isAvailable: Bool
    public private(set) var requests: [FaithfulnessRequest] = []
    private var verdicts: [FaithfulnessVerdict]

    public init(_ verdicts: [FaithfulnessVerdict] = [], isAvailable: Bool = true) {
      self.verdicts = verdicts
      self.isAvailable = isAvailable
    }

    public func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict {
      requests.append(request)
      return verdicts.isEmpty ? .unsure(.unavailable) : verdicts.removeFirst()
    }
  }
#endif
