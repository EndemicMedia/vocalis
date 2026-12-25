import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures

/// Root content of the app window: the canvas, with first run over it.
///
/// Owns the window's shell model and composes `VocalisCanvas` with the
/// destination views, the status banner and the Urgent board. This is the
/// single place where destination views plug in.
struct ContentView: View {
  let session: AppSession

  @Environment(\.scenePhase) private var scenePhase
  @State private var shell = AppShellModel()
  @State private var isUrgentOverFirstRun = false

  var body: some View {
    gated
      .overlay {
        if isUrgentOverFirstRun {
          UrgentStage(session: session) { isUrgentOverFirstRun = false }
            .accessibilityAddTraits(.isModal)
        }
      }
      // Listening never goes on unseen, whichever place is on screen.
      .onChange(of: scenePhase) { _, phase in
        switch phase {
        case .background: session.talkStore?.enteredBackground()
        case .active: session.talkStore?.becameActive()
        default: break
        }
      }
      // Posted when the iPad locks: other people's words go (`18` section 7.3).
      .onReceive(
        NotificationCenter.default.publisher(
          for: UIApplication.protectedDataWillBecomeUnavailableNotification)
      ) { _ in
        session.talkStore?.send(.deviceLocked)
      }
  }

  @ViewBuilder
  private var gated: some View {
    if let firstRun = session.firstRun {
      canvas.firstRun(firstRun, onUrgent: { isUrgentOverFirstRun = true })
    } else {
      canvas
    }
  }

  private var canvas: some View {
    let environment = session.environment
    return VocalisCanvas(
      shell: shell,
      conversationRunning: session.talkStore?.isConversationRunning ?? false,
      listening: session.talkStore?.listeningNotice(),
      content: { destination in
        DestinationRootView(
          destination: destination,
          screenIdentifier: ShellAccessibilityID.screen(destination),
          phraseRepository: environment.phraseRepository,
          historyRepository: environment.historyRepository,
          settingsRepository: environment.settingsRepository,
          ttsService: session.ttsService,
          ttsVoiceCatalog: environment.ttsVoiceCatalog,
          historyRecording: environment.historyRecording,
          talkStore: session.talkStore,
          conversationRepository: environment.conversationRepository,
          historyExporter: ConversationHistoryExporter(),
          modelProvider: environment.conversationReader
            as? any OnDeviceModelAvailabilityProviding,
          onConversationSettingsChange: { session.talkStore?.send(.settingsChanged($0)) },
          onRunSetupAgain: session.firstRun.map { firstRun -> (@MainActor () -> Void) in
            {
              // Set-up covers the canvas and its listening indicator.
              session.talkStore?.pauseMicrophone()
              _ = Task { await firstRun.restart() }
            }
          }
        ) {
          EmptyView()
        }
      },
      statusBanner: { presenter in
        StatusBannerHost(presenter: presenter)
      },
      urgentBoard: { close in
        UrgentStage(session: session, onClose: close)
      }
    )
  }
}

/// The Urgent board over the services of this launch.
private struct UrgentStage: View {
  let session: AppSession
  let onClose: @MainActor () -> Void

  var body: some View {
    let environment = session.environment
    Group {
      if let provider = environment.urgentPhraseProvider, let tts = session.savedVoiceTTSService,
        let voices = environment.ttsVoiceCatalog
      {
        UrgentBoardView(
          viewModel: UrgentBoardViewModel(
            provider: provider,
            ttsService: tts,
            voiceCatalog: voices,
            language: session.talkStore?.language ?? UrgentBoardViewModel.language(),
            historyRecording: environment.historyRecording),
          onClose: onClose)
      } else {
        UrgentUnavailableBoard(onClose: onClose)
      }
    }
    .background(VocalisColor.background.color)
    // Nothing may speak on its own under Urgent: this stops a countdown.
    .onAppear { session.talkStore?.send(.touched) }
  }
}

#Preview {
  ContentView(session: AppSession(environment: .test))
}
