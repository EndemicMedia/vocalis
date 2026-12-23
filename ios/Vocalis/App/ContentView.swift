import SwiftUI
import VocalisContracts
import VocalisFeatures

/// Root content of the app window: the canvas.
///
/// Owns the window's shell model and composes `VocalisCanvas` with the
/// destination views, the status banner and the Urgent board. This is the single place where
/// destination views plug in.
struct ContentView: View {
  @Environment(\.appEnvironment) private var appEnvironment
  @State private var shell = AppShellModel()

  var body: some View {
    VocalisCanvas(
      shell: shell,
      content: { destination in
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
      },
      urgentBoard: { close in
        UrgentBoard(
          provider: appEnvironment.urgentPhraseProvider,
          ttsService: appEnvironment.ttsService,
          onClose: close
        )
      }
    )
  }
}

#Preview {
  ContentView()
}
