import SwiftUI

/// Placeholder screen proving the V0 app launches.
struct VocalisView: View {
  /// Shows a `Test mode` marker that UI tests use to confirm the launch flag
  /// reached the view tree.
  var isTestMode = false

  var body: some View {
    VStack(spacing: 16) {
      Text("Vocalis")
        .font(.largeTitle.weight(.semibold))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("vocalis.placeholder.title")

      Text("Placeholder app shell")
        .font(.body)
        .foregroundStyle(.secondary)

      if isTestMode {
        Text("Test mode")
          .font(.footnote)
          .foregroundStyle(.secondary)
          .accessibilityIdentifier("vocalis.placeholder.testMode")
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(uiColor: .systemBackground))
    // Keep the root identifier on a container so child identifiers stay queryable.
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("vocalis.placeholder.root")
  }
}

#Preview {
  VocalisView()
}

#Preview("Test mode") {
  VocalisView(isTestMode: true)
}
