#if DEBUG
  import VocalisContracts

  /// Summarises by counting lines, so no spoken word reaches the summary.
  public actor FakePartnerSummarizer: PartnerSummarizing {
    public nonisolated var origin: ServiceOrigin { .fake }
    public private(set) var callCount = 0
    private var isFailing = false

    public init(isFailing: Bool = false) {
      self.isFailing = isFailing
    }

    public func summarize(newLines: [String], previous: String?, language: LanguageTag) async
      -> String?
    {
      callCount += 1
      if isFailing { return nil }
      let part = "heard \(newLines.count)"
      return previous.map { "\($0), \(part)" } ?? part
    }
  }
#endif
