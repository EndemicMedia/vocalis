/// How the composition root wires services for one launch.
public enum AppRunMode: String, Sendable, CaseIterable {
  /// Production wiring. Concrete services come from the VocalisKit service
  /// targets; until a service lands, its slot holds a placeholder.
  case live

  /// Test wiring. Only deterministic fakes from `VocalisTestSupport`: no real
  /// models, no network, no microphone. Selected by ``LaunchOptions``.
  case test

  /// Whether a service from `origin` may be wired in this run mode.
  ///
  /// Test mode accepts fakes only. Live mode accepts both, because services
  /// that have not landed yet are wired as placeholders.
  public func allows(_ origin: ServiceOrigin) -> Bool {
    switch self {
    case .live:
      return true
    case .test:
      return origin == .fake
    }
  }
}

/// Injection seam between the `Vocalis` app target and the view tree.
///
/// The app target is the single composition root: it builds one
/// `AppEnvironment` at launch from ``LaunchOptions`` and passes it to the
/// views. Views reach services only through the protocols stored here, never
/// through concrete types, and never downcast them.
///
/// Each contract freeze ticket (V2 to V8) adds its service protocols to
/// `Services/`. The same freeze ticket or that version's wiring ticket (V2-T02
/// for the V2 repositories) adds one protocol-typed property per protocol here
/// and lists it in ``services``, so the run-mode audit covers it.
///
/// Shell UI state (``ShellViewModel``, ``StatusPresenter``) is not stored
/// here. It is the same in both run modes, so UI tests exercise the real
/// shell; only services are swapped for fakes.
public struct AppEnvironment: Sendable {
  /// Run mode chosen at launch.
  public let runMode: AppRunMode

  /// Every service wired into this environment, in wiring order.
  ///
  /// The composition root and tests audit this list against ``runMode``; see
  /// ``disallowedServices``.
  public let services: [any AppService]

  /// Creates an environment for `runMode` that wires `services`.
  ///
  /// The initializer does not reject services; call
  /// ``wiresOnlyAllowedServices`` to audit the result.
  public init(runMode: AppRunMode, services: [any AppService] = []) {
    self.runMode = runMode
    self.services = services
  }

  /// `true` when every service is a fake and the app must not touch real
  /// models, the network, or the microphone.
  public var isTestMode: Bool {
    runMode == .test
  }

  /// Services whose ``AppService/origin`` ``runMode`` does not allow, in
  /// wiring order. Empty for a valid environment.
  public var disallowedServices: [any AppService] {
    services.filter { !runMode.allows($0.origin) }
  }

  /// `true` when ``runMode`` allows every wired service: in test mode, every
  /// service is a fake.
  public var wiresOnlyAllowedServices: Bool {
    disallowedServices.isEmpty
  }
}

extension AppEnvironment {
  /// Environment with fakes only.
  ///
  /// The safe default for previews and for any view tree that was not given an
  /// environment explicitly: forgetting to inject one never reaches a real
  /// service. It wires no services, so it also serves as the fail-closed
  /// fallback when a composed environment fails its audit.
  public static let test = AppEnvironment(runMode: .test)
}
