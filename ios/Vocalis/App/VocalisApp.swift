import SwiftUI
import UIKit
import VocalisContracts
import VocalisFeatures

@main
struct VocalisApp: App {
  private let environment: AppEnvironment
  @State private var session: AppSession

  init() {
    let environment = AppComposition.makeEnvironment()
    if environment.isTestMode {
      // UI tests wait on accessibility identifiers; no animations keeps them deterministic.
      UIView.setAnimationsEnabled(false)
    }
    // A share that was cut off must not leave its file behind.
    HistoryExportTemporaryFiles.removeAll()
    self.environment = environment
    _session = State(initialValue: AppSession(environment: environment))
  }

  var body: some Scene {
    WindowGroup {
      ContentView(session: session)
        .environment(\.appEnvironment, environment)
    }
    .commands {
      CanvasCommands()
    }
  }
}
