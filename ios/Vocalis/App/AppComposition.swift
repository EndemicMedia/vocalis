import Foundation
import VocalisContracts

/// Composition root: the only place that chooses concrete services.
///
/// Live mode wires real services as their tickets land. Test mode wires only
/// fakes from `VocalisTestSupport`, so UI tests never load a model, open a
/// network connection or start the microphone.
enum AppComposition {
  /// Builds the environment for this launch from the process flags.
  static func makeEnvironment(
    arguments: [String] = ProcessInfo.processInfo.arguments,
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> AppEnvironment {
    let options = LaunchOptions(arguments: arguments, environment: environment)
    switch options.runMode {
    case .live:
      return AppEnvironment(runMode: .live)
    case .test:
      return AppEnvironment(runMode: .test)
    }
  }
}
