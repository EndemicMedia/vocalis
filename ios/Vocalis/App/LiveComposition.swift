import VocalisContracts

/// Live wiring: real services from the VocalisKit service targets.
///
/// Must not import `VocalisTestSupport`. Until a service's live implementation
/// lands, its slot holds a placeholder with no model, network, microphone or
/// storage access. No service protocol is frozen before V2-T01, so V1 wires
/// one `PlaceholderAppService` for the base `AppService` contract.
enum LiveComposition {
  /// Builds the production environment.
  static func makeEnvironment() -> AppEnvironment {
    AppEnvironment(runMode: .live, services: [PlaceholderAppService()])
  }
}

/// Stand-in for a service whose live implementation has not landed yet.
///
/// It does nothing and touches no model, network, microphone or storage. Its
/// origin is `.fake` because it is not a real implementation.
struct PlaceholderAppService: AppService {
  var origin: ServiceOrigin { .fake }
}
