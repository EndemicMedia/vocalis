#if DEBUG
  import VocalisContracts

  /// Fake for the base ``AppService`` contract.
  ///
  /// Deterministic, with no model, network or microphone access. Its origin is
  /// always `.fake`, so ``AppRunMode/test`` accepts it. Service fakes added by
  /// the contract freeze tickets (for example `FakeTTSService`) follow the same
  /// `Fake<Protocol>` naming.
  public struct FakeAppService: AppService, Equatable {
    /// Always ``ServiceOrigin/fake``.
    public var origin: ServiceOrigin { .fake }

    /// Creates the fake.
    public init() {}
  }
#endif
