import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures

@main
struct VocalisApp: App {
  /// `nil` until the store is open, which happens after the first frame.
  @State private var launch: AppLaunch?
  private let clock = LaunchClock()

  init() {
    // A share that was cut off must not leave its file behind.
    HistoryExportTemporaryFiles.removeAll()
    // Test mode wires fakes, so there is nothing to wait for.
    if Self.isTestLaunch {
      // UI tests wait on accessibility identifiers; no animations keeps them deterministic.
      UIView.setAnimationsEnabled(false)
      _launch = State(initialValue: AppLaunch())
    }
  }

  private static var isTestLaunch: Bool {
    #if DEBUG
      LaunchOptions(
        arguments: ProcessInfo.processInfo.arguments,
        environment: ProcessInfo.processInfo.environment
      ).runMode == .test
    #else
      false
    #endif
  }

  /// UI tests ask for dark with a launch key: the device setting the test
  /// runner changes does not always reach the app. `nil` follows the system.
  private static var testColorScheme: ColorScheme? {
    #if DEBUG
      if isTestLaunch, ProcessInfo.processInfo.environment["VOCALIS_UITEST_APPEARANCE"] == "dark" {
        return .dark
      }
    #endif
    return nil
  }

  private func openStore() async {
    await clock.measureStoreOpening {
      await LiveLocalData.prepare()
      launch = AppLaunch()
    }
  }

  private func resetStore() {
    LiveLocalData.reset()
    launch = AppLaunch()
  }

  var body: some Scene {
    WindowGroup {
      if let launch {
        if let failure = launch.storeFailure {
          StoreFailureView(
            error: failure, language: UrgentBoardViewModel.language(),
            ttsService: launch.environment.ttsService, urgent: launch.urgent, onReset: resetStore)
        } else {
          ContentView(session: launch.session)
            .environment(\.appEnvironment, launch.environment)
            .preferredColorScheme(Self.testColorScheme)
        }
      } else {
        ProgressView()
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(VocalisColor.background.color)
          .task { await openStore() }
      }
    }
    .commands {
      CanvasCommands()
    }
  }
}

/// Time since the app value was created, logged as a content-free launch metric.
struct LaunchClock {
  private let start = ContinuousClock.now
  var log: (_ event: String, _ milliseconds: Int64) -> Void = { event, milliseconds in
    Log.lifecycle.info("\(event, privacy: .public) ms=\(milliseconds, privacy: .public)")
  }

  /// The two phases of startup: call once the first screen is up, then the
  /// store is opened.
  @MainActor
  func measureStoreOpening(_ open: @MainActor () async -> Void) async {
    record("launch.firstFrame")
    await open()
    record("launch.storeReady")
  }

  private func record(_ event: String) {
    let elapsed = (ContinuousClock.now - start).components
    log(event, elapsed.seconds * 1000 + elapsed.attoseconds / 1_000_000_000_000_000)
  }
}

/// Everything built from the store: rebuilt after a reset.
@MainActor
private struct AppLaunch {
  let environment: AppEnvironment
  let session: AppSession
  let storeFailure: RepositoryError?

  init() {
    environment = AppComposition.makeEnvironment()
    session = AppSession(environment: environment)
    storeFailure = Self.storeFailure(in: environment)
  }

  private static func storeFailure(in environment: AppEnvironment) -> RepositoryError? {
    guard environment.isTestMode else { return LiveLocalData.openFailure }
    #if DEBUG
      // UI tests cannot damage a store, so a launch key stands in.
      if ProcessInfo.processInfo.environment["VOCALIS_UITEST_STORE_FAILURE"] == "1" {
        return .storeCorrupted
      }
    #endif
    return nil
  }

  /// The urgent sentences over the services that need no store.
  var urgent: UrgentBoardViewModel? {
    guard let provider = environment.urgentPhraseProvider, let tts = environment.ttsService,
      let voices = environment.ttsVoiceCatalog
    else { return nil }
    return UrgentBoardViewModel(
      provider: provider, ttsService: tts, voiceCatalog: voices,
      language: UrgentBoardViewModel.language())
  }
}
