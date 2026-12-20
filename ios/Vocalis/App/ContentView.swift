import SwiftUI
import VocalisContracts

/// Root content of the app window: the adaptive shell.
///
/// Owns the window's shell model and composes `VocalisShellView` with the
/// destination views and the status banner. This is the single place where
/// destination views plug in: when `VocalisFeatures` (V1-T06, V1-T07) and the
/// design system banner (V1-T08) land, only the two builders here change.
struct ContentView: View {
  @Environment(\.appEnvironment) private var appEnvironment
  @State private var shell = AppShellModel()

  var body: some View {
    VocalisShellView(
      shell: shell,
      destination: { destination in
        ShellPlaceholderScreen(
          destination: destination,
          isTestMode: appEnvironment.isTestMode
        )
      },
      statusBanner: { presenter in
        ShellStatusBar(presenter: presenter)
      }
    )
  }
}

#Preview {
  ContentView()
}
