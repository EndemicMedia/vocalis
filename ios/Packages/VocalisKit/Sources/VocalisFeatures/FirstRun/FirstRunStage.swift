import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The first-run stage: one question per step on a flat background, with
/// Urgent reachable when the host gives an action for it.
public struct FirstRunStage: View {
  private let viewModel: FirstRunViewModel
  private let strings: SettingsStrings
  private let onUrgent: (@MainActor () -> Void)?

  public init(
    viewModel: FirstRunViewModel,
    strings: SettingsStrings = SettingsStrings(),
    onUrgent: (@MainActor () -> Void)? = nil
  ) {
    self.viewModel = viewModel
    self.strings = strings
    self.onUrgent = onUrgent
  }

  public var body: some View {
    VStack(spacing: VocalisSpacing.m) {
      if let step = viewModel.step {
        header(step)
        ScrollView {
          content(step)
            .frame(maxWidth: VocalisContentWidth.readable)
            .frame(maxWidth: .infinity)
        }
      }
      if let onUrgent {
        HStack {
          Spacer()
          UrgentButton(action: onUrgent)
        }
      }
    }
    .vocalisPadding(VocalisSpacing.l)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .vocalisBackground(.background)
  }

  private func header(_ step: FirstRunViewModel.Step) -> some View {
    HStack {
      if step != .notice {
        VocalisButton(.plain, size: .small) {
          viewModel.back()
        } label: {
          Label(strings(.back), systemImage: "chevron.backward")
        }
        .accessibilityIdentifier(SettingsAccessibilityID.firstRunBack)
      }
      Spacer()
      Text(
        verbatim: strings.format(
          .progress, step.rawValue, FirstRunViewModel.Step.allCases.count)
      )
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      Spacer()
      VocalisButton(.text, size: .small) {
        Task { await viewModel.skip() }
      } label: {
        Text(verbatim: strings(.skip))
      }
      .accessibilityIdentifier(SettingsAccessibilityID.firstRunSkip)
    }
  }

  private func content(_ step: FirstRunViewModel.Step) -> some View {
    VStack(spacing: VocalisSpacing.m) {
      Text(verbatim: strings(step == .notice ? .noticeTitle : .answerTitle))
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textPrimary)
        .multilineTextAlignment(.center)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(SettingsAccessibilityID.firstRunStep(step.rawValue))
      switch step {
      case .notice: notice
      case .answeringStyle: answers
      }
    }
  }

  @ViewBuilder private var notice: some View {
    ForEach(
      [SettingsStringKey.noticeAccount, .noticeAudio, .noticeOthers, .noticeWrong], id: \.self
    ) { key in
      Text(verbatim: strings(key))
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    VocalisButton(.filled, size: .large) {
      Task { await viewModel.acceptNotice() }
    } label: {
      Text(verbatim: strings(.proceed))
    }
    .accessibilityIdentifier(SettingsAccessibilityID.firstRunContinue)
  }

  @ViewBuilder private var answers: some View {
    Text(verbatim: strings(.answerNote))
      .vocalisFont(.body)
      .vocalisForeground(.textSecondary)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
    ForEach(AnsweringStyle.allCases, id: \.self) { style in
      SettingsChoiceRow(
        title: strings(style == .vocalisSpeaks ? .answerVocalis : .answerMe),
        detail: strings(style == .vocalisSpeaks ? .answerVocalisDetail : .answerMeDetail),
        isSelected: false,
        identifier: SettingsAccessibilityID.firstRunAnswer(style.rawValue),
        minimumHeight: 120
      ) {
        Task { await viewModel.choose(style) }
      }
    }
  }
}

extension View {
  /// Puts the first-run stage over this view until it is finished. The view
  /// underneath is hidden from touch and assistive technology meanwhile.
  public func firstRun(
    _ viewModel: FirstRunViewModel,
    strings: SettingsStrings = SettingsStrings(),
    onUrgent: (@MainActor () -> Void)? = nil
  ) -> some View {
    modifier(FirstRunGate(viewModel: viewModel, strings: strings, onUrgent: onUrgent))
  }
}

private struct FirstRunGate: ViewModifier {
  let viewModel: FirstRunViewModel
  let strings: SettingsStrings
  let onUrgent: (@MainActor () -> Void)?

  func body(content: Content) -> some View {
    let isCovering = viewModel.phase != .done
    content
      .accessibilityHidden(isCovering)
      .allowsHitTesting(!isCovering)
      .overlay {
        if isCovering {
          FirstRunStage(viewModel: viewModel, strings: strings, onUrgent: onUrgent)
            .accessibilityAddTraits(.isModal)
        }
      }
      .task { await viewModel.load() }
  }
}
