#if DEBUG
  import VocalisContracts

  /// Scripted ``ConversationReader`` and availability for tests and UI tests.
  public actor FakeConversationReader: ConversationReader, PartnerSummarizing,
    OnDeviceModelAvailabilityProviding
  {
    public nonisolated var origin: ServiceOrigin { .fake }

    private let availabilityValue: OnDeviceModelAvailability
    private let reading: ConversationReading
    private let impressionValue: ReplyImpression?
    public private(set) var readLines: [[String]] = []

    public init(
      availability: OnDeviceModelAvailability = .available,
      reading: ConversationReading = .unclear,
      impression: ReplyImpression? = nil
    ) {
      availabilityValue = availability
      self.reading = reading
      impressionValue = impression
    }

    public func availability(for language: LanguageTag) async -> OnDeviceModelAvailability {
      availabilityValue
    }

    public func read(lines: [String], language: LanguageTag) async -> ConversationReading {
      readLines.append(lines)
      return availabilityValue.isAvailable ? reading : .unclear
    }

    public func impression(of reply: String, after lines: [String], language: LanguageTag) async
      -> ReplyImpression?
    {
      availabilityValue.isAvailable ? impressionValue : nil
    }

    public func summarize(newLines: [String], previous: String?, language: LanguageTag) async
      -> String?
    {
      // A count only, so a test summary never holds the partner's words.
      availabilityValue.isAvailable ? "heard \(newLines.count)" : nil
    }
  }
#endif
