import SwiftUI
import VocalisContracts
import VocalisFeatures

/// Root content of the app window: the adaptive shell.
///
/// Owns the window's shell model and composes `VocalisShellView` with the
/// destination views and the status banner. This is the single place where
/// destination views plug in.
struct ContentView: View {
  @Environment(\.appEnvironment) private var appEnvironment
  @State private var shell = AppShellModel()

  var body: some View {
    VocalisShellView(
      shell: shell,
      destination: { destination in
        DestinationRootView(
          destination: destination,
          screenIdentifier: ShellAccessibilityID.screen(destination),
          phraseRepository: appEnvironment.phraseRepository,
          historyRepository: appEnvironment.historyRepository,
          settingsRepository: appEnvironment.settingsRepository,
          ttsService: appEnvironment.ttsService,
          ttsVoiceCatalog: appEnvironment.ttsVoiceCatalog,
          historyRecording: appEnvironment.historyRecording,
          expansionService: appEnvironment.expansionService,
          candidateSaving: appEnvironment.candidateSaving
        ) {
          EmptyView()
        }
      },
      statusBanner: { presenter in
        StatusBannerHost(presenter: presenter)
      }
    )
  }
}

#Preview {
  ContentView()
}
