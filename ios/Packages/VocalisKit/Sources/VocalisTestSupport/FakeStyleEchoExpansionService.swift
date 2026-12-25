#if DEBUG
  import Foundation
  import VocalisContracts

  /// Fake ``ExpansionService`` whose output shows the style it was given, so
  /// E2E-05 can assert that a style change reaches the next expansion (V5-T10).
  ///
  /// No model runs. The candidate text is the fragment followed by
  /// ``marker(for:)``. ``requests`` records every valid call, so E2E-05b can
  /// assert that the urgent path made none.
  public actor FakeStyleEchoExpansionService: ExpansionService {
    public nonisolated var origin: ServiceOrigin { .fake }

    public private(set) var requests: [ExpansionRequest] = []

    private let isModelAvailable: Bool

    /// Pass `false` for an absent or unloaded model: every valid call throws
    /// ``ExpansionError/modelUnavailable``.
    public init(isModelAvailable: Bool = true) {
      self.isModelAvailable = isModelAvailable
    }

    /// Content-free summary of the style fields of `style`, for example
    /// `[warm short informal]`, or `[default]` for no style. Custom
    /// instructions and emoji show only as `+instructions` and `+emoji`.
    public static func marker(for style: StyleContent?) -> String {
      guard let style else { return "[default]" }
      var parts = [style.tone.rawValue, style.length.rawValue, style.formality.rawValue]
      if style.emojiAllowed { parts.append("+emoji") }
      if style.customInstructions != nil { parts.append("+instructions") }
      return "[\(parts.joined(separator: " "))]"
    }

    public func expand(_ request: ExpansionRequest) async throws(ExpansionError) -> ExpansionResult
    {
      try request.validate()
      requests.append(request)
      guard isModelAvailable else { throw .modelUnavailable }

      let marker = Self.marker(for: request.styleProfile?.content)
      var candidates = [
        Candidate(
          text: "\(request.fragment) \(marker)", rank: 1,
          toneHint: request.isUrgent ? .urgent : .neutral)
      ]
      if request.isQuickWitEnabled, !request.isUrgent, request.maxCandidates > 1 {
        candidates.append(
          Candidate(
            text: "\(request.fragment) \(marker) [quick-wit]", rank: 2,
            toneHint: .playful, isQuickWit: true))
      }
      return ExpansionResult(candidates: candidates)
    }

    public func cancel() async {}
  }
#endif
