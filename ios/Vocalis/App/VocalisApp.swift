import SwiftUI
import UIKit
import VocalisContracts
import VocalisFeatures

@main
struct VocalisApp: App {
  @State private var environment: AppEnvironment
  @State private var session: AppSession
  @State private var storeFailure: RepositoryError?

  init() {
    let environment = AppComposition.makeEnvironment()
    if environment.isTestMode {
      // UI tests wait on accessibility identifiers; no animations keeps them deterministic.
      UIView.setAnimationsEnabled(false)
    }
    // A share that was cut off must not leave its file behind.
    HistoryExportTemporaryFiles.removeAll()
    _environment = State(initialValue: environment)
    _session = State(initialValue: AppSession(environment: environment))
    _storeFailure = State(initialValue: Self.storeFailure(in: environment))
  }

  private static func storeFailure(in environment: AppEnvironment) -> RepositoryError? {
    environment.isTestMode ? nil : LiveLocalData.openFailure
  }

  private func resetStore() {
    LiveLocalData.reset()
    environment = AppComposition.makeEnvironment()
    session = AppSession(environment: environment)
    storeFailure = Self.storeFailure(in: environment)
  }

  var body: some Scene {
    WindowGroup {
      if let storeFailure {
        StoreFailureView(
          error: storeFailure, language: UrgentBoardViewModel.language(),
          ttsService: environment.ttsService, onReset: resetStore)
      } else {
        ContentView(session: session)
          .environment(\.appEnvironment, environment)
      }
    }
    .commands {
      CanvasCommands()
    }
  }
}
