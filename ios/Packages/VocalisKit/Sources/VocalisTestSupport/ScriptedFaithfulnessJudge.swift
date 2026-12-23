import VocalisContracts

/// Returns the scripted verdicts in order, then `.unsure(.unavailable)`.
public actor ScriptedFaithfulnessJudge: FaithfulnessJudging {
  public nonisolated var origin: ServiceOrigin { .fake }
  public private(set) var requests: [FaithfulnessRequest] = []
  private var verdicts: [FaithfulnessVerdict]

  public init(_ verdicts: [FaithfulnessVerdict] = []) {
    self.verdicts = verdicts
  }

  public func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict {
    requests.append(request)
    return verdicts.isEmpty ? .unsure(.unavailable) : verdicts.removeFirst()
  }
}
