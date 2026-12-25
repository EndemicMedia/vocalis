import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Simple or Standard, and a switch for each reading of Standard.
struct ShowingSettingsSection: View {
  let viewModel: SettingsViewModel
  let strings: SetupStrings

  var body: some View {
    SettingsCard(title: strings("How much to show", "Quanto mostrar")) {
      ForEach(ReadingLevel.allCases, id: \.self) { level in
        SettingsChoiceRow(
          title: strings.title(of: level),
          detail: strings.detail(of: level),
          isSelected: viewModel.conversation.readingLevel == level,
          identifier: "settings-level-\(level.rawValue)"
        ) {
          viewModel.setReadingLevel(level)
        }
      }
      Text(verbatim: strings.readingDisclaimer)
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    if viewModel.conversation.showsReadings {
      SettingsCard(title: strings("Readings", "Leituras")) {
        ForEach(ReadingOption.allCases, id: \.self) { kind in
          Toggle(isOn: binding(kind)) {
            Text(verbatim: title(kind)).vocalisFont(.body)
          }
          .frame(minHeight: VocalisTouchTarget.primary)
          .accessibilityIdentifier("settings-reading-\(kind.rawValue)")
        }
      }
    }
  }

  private func binding(_ kind: ReadingOption) -> Binding<Bool> {
    Binding(
      get: { viewModel.conversation.shows(kind) },
      set: { viewModel.setShows(kind, $0) })
  }

  private func title(_ kind: ReadingOption) -> String {
    switch kind {
    case .tone: strings("Tone", "Tom")
    case .style: strings("Style", "Estilo")
    case .impression: strings("How it may land", "Como pode soar")
    }
  }
}

/// The state of the model. Nothing to add or remove: it is the system's.
struct ModelSettingsSection: View {
  let viewModel: SettingsViewModel
  let strings: SetupStrings

  var body: some View {
    SettingsCard(title: strings("AI on this iPad", "IA neste iPad")) {
      Text(verbatim: strings.modelStatus(viewModel.modelAvailability))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("settings-model-status")
      Text(verbatim: strings.worksWithoutModel)
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}

/// Set-up again.
///
/// Tap or hold and sounds are stored choices without a control: nothing honours
/// them yet.
struct AccessibilitySettingsSection: View {
  let setUpAgainTitle: String
  let onRunSetupAgain: (@MainActor () -> Void)?

  var body: some View {
    if let onRunSetupAgain {
      VocalisButton(.outline) {
        onRunSetupAgain()
      } label: {
        Text(verbatim: setUpAgainTitle)
      }
      .accessibilityIdentifier(SettingsAccessibilityID.setupAgain)
    }
  }
}

/// What is kept, in words.
struct PrivacySettingsCard: View {
  let strings: SetupStrings

  var body: some View {
    SettingsCard(title: strings("What is kept", "O que é guardado")) {
      ForEach(lines, id: \.self) { line in
        Text(verbatim: line)
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("settings-privacy")
  }

  private var lines: [String] {
    [
      strings.microphoneNotice,
      strings(
        "Other people's words are not kept, only a short summary. Summaries are not in the iPad's backup.",
        "As palavras das outras pessoas não são guardadas, só um resumo curto. Os resumos não entram no backup do iPad."
      ),
      strings(
        "In History you can delete one conversation or clear everything.",
        "No Histórico você pode apagar uma conversa ou limpar tudo."),
    ]
  }
}
