import Foundation
import VocalisContracts

/// Composition root: the only place that chooses concrete services.
///
/// `LaunchOptions` picks the run mode. Live mode wires services through
/// `LiveComposition`. Test mode wires only fakes from `VocalisTestSupport`
/// through `TestComposition`, so UI tests never load a model, open a network
/// connection or start the microphone. Test mode exists only in Debug builds:
/// a Release build ignores the flags and always composes live. Every environment is audited before it
/// reaches the view tree.
enum AppComposition {
  /// Builds the environment for this launch from the process flags.
  static func makeEnvironment(
    arguments: [String] = ProcessInfo.processInfo.arguments,
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> AppEnvironment {
    makeEnvironment(options: LaunchOptions(arguments: arguments, environment: environment))
  }

  /// Builds the environment for the run mode in `options`.
  static func makeEnvironment(options: LaunchOptions) -> AppEnvironment {
    #if DEBUG
      if options.runMode == .test {
        return audited(TestComposition.makeEnvironment())
      }
    #endif
    // The app's `init` runs on the main thread; the live speech engine is
    // main-actor bound.
    return audited(MainActor.assumeIsolated { LiveComposition.makeEnvironment() })
  }

  /// Returns `environment` when its run mode allows every wired service.
  ///
  /// Otherwise it fails closed: it logs a fault and returns
  /// `AppEnvironment.test`, which wires no services and no repositories. A
  /// wiring mistake can then never put a real model, network, microphone or
  /// persistent-store service into a test run. Repositories passed to
  /// `AppEnvironment` are listed in its `services`, so this audit covers
  /// every wired repository too.
  static func audited(_ environment: AppEnvironment) -> AppEnvironment {
    let mode = environment.runMode.rawValue
    guard environment.wiresOnlyAllowedServices else {
      let disallowed = environment.disallowedServices.count
      Log.composition.fault(
        "composition.rejected mode=\(mode, privacy: .public) disallowed=\(disallowed, privacy: .public)"
      )
      return .test
    }
    let count = environment.services.count
    Log.composition.info(
      "composition.ready mode=\(mode, privacy: .public) services=\(count, privacy: .public)"
    )
    return environment
  }
}
