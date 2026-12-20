import SwiftUI
import VocalisContracts

extension EnvironmentValues {
  /// Services for the current launch, set once by `VocalisApp`.
  ///
  /// Defaults to `AppEnvironment.test`, so a view tree without an injected
  /// environment, such as a preview, never reaches a real service.
  ///
  /// The key lives in the app target because `VocalisContracts` is
  /// Foundation-only. Views in `VocalisFeatures` cannot read it; the app shell
  /// passes them protocol-typed dependencies through their initializers.
  @Entry var appEnvironment: AppEnvironment = .test
}
