import SwiftUI
import UIKit
import VocalisContracts
import VocalisFeatures

@main
struct VocalisApp: App {
  private let environment: AppEnvironment

  init() {
    let environment = AppComposition.makeEnvironment()
    if environment.isTestMode {
      // UI tests wait on accessibility identifiers; no animations keeps them deterministic.
      UIView.setAnimationsEnabled(false)
    }
    self.environment = environment
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environment(\.appEnvironment, environment)
    }
    .commands {
      CanvasCommands()
    }
  }
}
