import SwiftUI

/// Placeholder screen proving the V0 app launches.
struct VocalisView: View {
  var body: some View {
    VStack(spacing: 16) {
      Text("Vocalis")
        .font(.largeTitle.weight(.semibold))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("vocalis.placeholder.title")

      Text("Placeholder app shell")
        .font(.body)
        .foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(uiColor: .systemBackground))
    .accessibilityIdentifier("vocalis.placeholder.root")
  }
}

#Preview {
  VocalisView()
}
