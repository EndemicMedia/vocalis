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
        .foregroundStyle(.black)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("vocalis.placeholder.title")

      if isTestMode {
        Text("Test mode")
          .font(.footnote)
          .foregroundStyle(.primary)
          .accessibilityIdentifier("vocalis.placeholder.testMode")
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.white)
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
