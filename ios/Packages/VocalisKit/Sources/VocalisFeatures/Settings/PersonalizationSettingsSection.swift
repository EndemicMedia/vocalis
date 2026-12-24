import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Language, name, style and the user's own instructions.
struct PersonalizationSettingsSection: View {
  let viewModel: SettingsViewModel
  let strings: SettingsStrings

  @State private var name = ""
  @State private var instructions = ""

  init(viewModel: SettingsViewModel, strings: SettingsStrings) {
    self.viewModel = viewModel
    self.strings = strings
  }

  var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      languageCard
      nameCard
      styleCard
      instructionsCard
    }
    .onAppear {
      name = viewModel.profile.displayName ?? ""
      instructions = viewModel.personalization.instructions
    }
    .onChange(of: viewModel.hasLoaded) {
      name = viewModel.profile.displayName ?? ""
      instructions = viewModel.personalization.instructions
    }
  }

  private var languageCard: some View {
    SettingsCard(title: strings(.languageTitle)) {
      ForEach(LanguageTag.mvpLanguages, id: \.self) { language in
        SettingsChoiceRow(
          title: languageName(language),
          isSelected: viewModel.profile.primaryLanguage == language,
          identifier: SettingsAccessibilityID.language(language.rawValue)
        ) {
          viewModel.setLanguage(language)
        }
      }
    }
  }

  /// Each language is named in itself.
  private func languageName(_ language: LanguageTag) -> String {
    let locale = Locale(identifier: language.rawValue)
    return locale.localizedString(forIdentifier: language.rawValue)?
      .capitalized(with: locale) ?? language.rawValue
  }

  private var nameCard: some View {
    SettingsCard(title: strings(.nameTitle)) {
      TextField(strings(.nameTitle), text: $name)
        .textFieldStyle(.roundedBorder)
        .vocalisFont(.body)
        .frame(minHeight: VocalisTouchTarget.minimum)
        .accessibilityIdentifier(SettingsAccessibilityID.name)
        .onChange(of: name) { viewModel.setDisplayName(name) }
    }
  }

  private var styleCard: some View {
    SettingsCard(title: strings(.styleTitle)) {
      Text(verbatim: strings(.styleNote))
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
      styleRow(nil, .styleNone)
      styleRow(.casual, .styleCasual)
      styleRow(.formal, .styleFormal)
      styleRow(.warm, .styleWarm)
      styleRow(.concise, .styleShort)
      styleRow(.witty, .stylePlayful)
    }
  }

  private func styleRow(_ style: StyleKind?, _ key: SettingsStringKey) -> some View {
    SettingsChoiceRow(
      title: strings(key),
      isSelected: viewModel.personalization.style == style,
      identifier: SettingsAccessibilityID.style(style?.rawValue ?? "none")
    ) {
      viewModel.setStyle(style)
    }
  }

  private var instructionsCard: some View {
    let limit = StyleContent.maximumInstructionsLength
    return SettingsCard(title: strings(.instructionsTitle)) {
      Text(verbatim: strings(.instructionsNote))
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
      TextEditor(text: $instructions)
        .vocalisFont(.body)
        .frame(minHeight: 120)
        .overlay {
          RoundedRectangle(cornerRadius: VocalisRadius.medium)
            .strokeBorder(VocalisColor.border.color)
            .allowsHitTesting(false)
        }
        .accessibilityLabel(Text(verbatim: strings(.instructionsTitle)))
        .accessibilityIdentifier(SettingsAccessibilityID.instructions)
        .onChange(of: instructions) {
          if instructions.count > limit { instructions = String(instructions.prefix(limit)) }
          viewModel.setInstructions(instructions)
        }
      HStack {
        Text(verbatim: strings.format(.instructionsCount, instructions.count, limit))
          .vocalisFont(.footnote)
          .vocalisForeground(.textSecondary)
        Spacer()
        VocalisButton(.plain, size: .small) {
          instructions = ""
        } label: {
          Text(verbatim: strings(.instructionsReset))
        }
        .accessibilityIdentifier(SettingsAccessibilityID.instructionsReset)
      }
    }
  }
}
