import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Answering style, mode, delay and what happens when Vocalis is not sure.
struct ConversationSettingsSection: View {
  let viewModel: SettingsViewModel
  let strings: SettingsStrings

  var body: some View {
    answeringStyleCard
    modeCard
    ForEach(viewModel.modes.filter { $0 != .choose }, id: \.self) { mode in
      automaticCard(mode)
    }
  }

  private var answeringStyleCard: some View {
    SettingsCard(title: strings(.answerTitle)) {
      ForEach(AnsweringStyle.allCases, id: \.self) { style in
        SettingsChoiceRow(
          title: strings(style == .vocalisSpeaks ? .answerVocalis : .answerMe),
          detail: strings(style == .vocalisSpeaks ? .answerVocalisDetail : .answerMeDetail),
          isSelected: viewModel.conversation.answeringStyle == style,
          identifier: SettingsAccessibilityID.answer(style.rawValue)
        ) {
          viewModel.setAnsweringStyle(style)
        }
      }
    }
  }

  private var modeCard: some View {
    SettingsCard(title: strings(.modeTitle)) {
      ForEach(viewModel.modes, id: \.self) { mode in
        SettingsChoiceRow(
          title: title(mode),
          detail: detail(mode),
          isSelected: viewModel.mode == mode,
          identifier: SettingsAccessibilityID.mode(mode.rawValue),
          minimumHeight: 88
        ) {
          viewModel.selectMode(mode)
        }
        if viewModel.modeAwaitingConfirmation == mode {
          confirmation
        }
      }
    }
  }

  private var confirmation: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: strings(.modeConfirm))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      HStack(spacing: VocalisSpacing.s) {
        VocalisButton(.filled) {
          viewModel.confirmMode()
        } label: {
          Text(verbatim: strings(.modeTurnOn))
        }
        .accessibilityIdentifier(SettingsAccessibilityID.modeTurnOn)
        VocalisButton(.plain) {
          viewModel.cancelModeConfirmation()
        } label: {
          Text(verbatim: strings(.modeCancel))
        }
        .accessibilityIdentifier(SettingsAccessibilityID.modeCancel)
      }
    }
  }

  private func automaticCard(_ mode: ConversationMode) -> some View {
    SettingsCard(title: title(mode)) {
      delayStepper(mode)
      Text(verbatim: strings(.unsureTitle))
        .vocalisFont(.bodyEmphasized)
        .vocalisForeground(.textPrimary)
      let behaviour = viewModel.conversation.unsureBehaviour(for: mode)
      unsureRow(mode, "choices", .unsureShow, behaviour == .showChoices, .showChoices)
      unsureRow(mode, "own-words", .unsureOwn, behaviour == .speakOwnWords, .speakOwnWords)
      let seconds = countdown(behaviour)
      unsureRow(
        mode, "countdown", .unsureCountdown, seconds != nil,
        .showChoicesThenSpeak(after: seconds ?? UnsureBehaviour.defaultCountdown))
      if let seconds {
        countdownStepper(mode, seconds: seconds)
      }
    }
  }

  private func unsureRow(
    _ mode: ConversationMode, _ choice: String, _ key: SettingsStringKey, _ isSelected: Bool,
    _ value: UnsureBehaviour
  ) -> some View {
    SettingsChoiceRow(
      title: strings(key),
      isSelected: isSelected,
      identifier: SettingsAccessibilityID.unsure(mode.rawValue, choice)
    ) {
      viewModel.setUnsureBehaviour(value, for: mode)
    }
  }

  private func countdown(_ behaviour: UnsureBehaviour) -> TimeInterval? {
    if case .showChoicesThenSpeak(let seconds) = behaviour { return seconds }
    return nil
  }

  private func delayStepper(_ mode: ConversationMode) -> some View {
    let value = viewModel.conversation.delay(for: mode)
    return Stepper(
      value: Binding(get: { value }, set: { viewModel.setDelay($0, for: mode) }),
      in: ConversationSettings.delayRange,
      step: 1
    ) {
      Text(
        verbatim: strings.format(
          .delayTitle, value.formatted(.number.precision(.fractionLength(0...1))))
      )
      .vocalisFont(.body)
      .vocalisForeground(.textPrimary)
    }
    .frame(minHeight: VocalisTouchTarget.primary)
    .accessibilityIdentifier(SettingsAccessibilityID.delay(mode.rawValue))
  }

  private func countdownStepper(_ mode: ConversationMode, seconds: TimeInterval) -> some View {
    Stepper(
      value: Binding(
        get: { seconds },
        set: { viewModel.setUnsureBehaviour(.showChoicesThenSpeak(after: $0), for: mode) }),
      in: UnsureBehaviour.countdownRange,
      step: 1
    ) {
      Text(verbatim: strings.format(.countdownTitle, Int(seconds.rounded())))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
    }
    .frame(minHeight: VocalisTouchTarget.primary)
    .accessibilityIdentifier(SettingsAccessibilityID.countdown(mode.rawValue))
  }

  private func title(_ mode: ConversationMode) -> String {
    switch mode {
    case .choose: strings(.modeChoose)
    case .quick: strings(.modeQuick)
    case .live: strings(.modeLive)
    }
  }

  private func detail(_ mode: ConversationMode) -> String {
    switch mode {
    case .choose: strings(.modeChooseDetail)
    case .quick: strings(.modeQuickDetail)
    case .live: strings(.modeLiveDetail)
    }
  }
}
