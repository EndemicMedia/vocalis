import SwiftUI
import VocalisContracts

extension EnvironmentValues {
  /// Services for the current launch, set once by `VocalisApp`.
  ///
  /// Defaults to `AppEnvironment.test`, so a view tree without an injected
  /// environment, such as a preview, never reaches a real service.
  @Entry var appEnvironment: AppEnvironment = .test
}
