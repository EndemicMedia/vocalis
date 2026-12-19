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
/// `AppEnvironment` at launch and passes it to the views. Views reach services
/// only through the protocols stored here, never through concrete types.
///
/// Each contract freeze ticket (V1 to V8) adds one property per frozen service
/// protocol from `Services/`.
public struct AppEnvironment: Sendable {
  /// Run mode chosen at launch.
  public let runMode: AppRunMode

  /// Creates an environment for `runMode`.
  public init(runMode: AppRunMode) {
    self.runMode = runMode
  }

  /// `true` when every service is a fake and the app must not touch real
  /// models, the network, or the microphone.
  public var isTestMode: Bool {
    runMode == .test
  }
}

extension AppEnvironment {
  /// Environment with fakes only.
  ///
  /// The safe default for previews and for any view tree that was not given an
  /// environment explicitly: forgetting to inject one never reaches a real
  /// service.
  public static let test = AppEnvironment(runMode: .test)
}
