import SwiftUI

/// Root content for the empty V0 app shell.
///
/// V1 replaces this thin wrapper with the navigation shell while the app
/// entry point stays stable.
struct ContentView: View {
  var body: some View {
    VocalisView()
  }
}

#Preview {
  ContentView()
}
