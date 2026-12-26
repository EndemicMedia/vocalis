import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The speaking capsule of section 6.8: what is being said, Show large and
/// Stop, then Again once the speech ended. It also carries the voice notice
/// and the fallback after a failed speak (FR-058, NFR-034), so the text never
/// disappears.
struct SpeakingCapsule: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  let viewModel: PhraseSpeakViewModel
  var strings = PhraseSpeakStrings()
  var outputStrings = OutputCardStrings()
  var canvasStrings = CanvasStrings()
  let onShowLarge: @MainActor (String) -> Void

  private var card: OutputCardViewModel { viewModel.outputCard }

  var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      if let notice = viewModel.voiceNotice {
        voiceNotice(notice)
      }
      status
      spokenText
      if let failure = viewModel.failure {
        errorText(failure)
        fallback
      }
      controls
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisSurface(
      .control, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    )
    .padding(.horizontal, VocalisSpacing.m)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(verbatim: outputStrings.cardLabel))
    .accessibilityIdentifier(OutputCardAccessibilityID.card)
    .onChange(of: card.stateChangeCount, initial: true) { _, _ in announce() }
  }

  private func announce() {
    guard
      let announcement = outputStrings.announcement(
        for: card.speakingState, hasText: card.hasDisplayedText)
    else { return }
    AccessibilityNotification.Announcement(announcement).post()
  }

  private var status: some View {
    let text = outputStrings.statusText(
      for: card.speakingState, hasText: card.hasDisplayedText)
    return Label {
      Text(verbatim: text)
    } icon: {
      Image(
        systemName: outputStrings.statusSymbolName(
          for: card.speakingState, hasText: card.hasDisplayedText)
      )
      .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(viewModel.failure == nil ? .textSecondary : .statusError)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: text))
    .accessibilityIdentifier(OutputCardAccessibilityID.status)
  }

  private var spokenText: some View {
    Text(verbatim: viewModel.displayedText ?? "")
      .vocalisFont(.communication)
      .vocalisForeground(.textPrimary)
      .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 1)
      .accessibilityIdentifier(OutputCardAccessibilityID.text)
  }

  private func errorText(_ failure: TTSError) -> some View {
    Label(outputStrings.errorText(for: failure), systemImage: "exclamationmark.triangle.fill")
      .vocalisFont(.callout)
      .vocalisForeground(.statusError)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier(OutputCardAccessibilityID.error)
  }

  private var controls: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.m) { controlButtons }
      VStack(alignment: .leading, spacing: VocalisSpacing.s) { controlButtons }
    }
  }

  @ViewBuilder
  private var controlButtons: some View {
    stopButton
    if !viewModel.isSpeaking && card.canReplay {
      againButton
    }
    showLargeButton
  }

  private var stopButton: some View {
    VocalisButton(.stop, isStopActive: viewModel.isSpeaking) {
      Task { await viewModel.stop() }
    } label: {
      Label(outputStrings.stopAction, systemImage: "stop.fill")
    }
    .disabled(!viewModel.canStop)
    .accessibilityHint(Text(verbatim: outputStrings.stopHint))
    .accessibilityIdentifier(OutputCardAccessibilityID.stop)
  }

  private var againButton: some View {
    VocalisButton(.plain) {
      Task { await viewModel.replay() }
    } label: {
      Label(
        outputStrings.replayAction(for: card.speakingState), systemImage: "arrow.clockwise")
    }
    .accessibilityHint(Text(verbatim: outputStrings.replayHint(for: card.speakingState)))
    .accessibilityIdentifier(OutputCardAccessibilityID.replay)
  }

  private var showLargeButton: some View {
    VocalisButton(.plain) {
      onShowLarge(viewModel.displayedText ?? "")
    } label: {
      Label(
        canvasStrings.string(CanvasStringKey.showLarge),
        systemImage: "arrow.up.left.and.arrow.down.right")
    }
    .accessibilityIdentifier("output-show-large")
  }

  private func voiceNotice(_ notice: PhraseVoiceNotice) -> some View {
    let text =
      switch notice {
      case .usingFallback(let language, let voiceName):
        strings.voiceFallbackText(language: language, voiceName: voiceName)
      case .noVoiceAvailable(let language):
        strings.noVoiceText(language: language)
      }
    return Label(text, systemImage: "speaker.slash.fill")
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier(PhrasesAccessibilityID.speakVoiceNotice)
  }

  private var fallback: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: strings.fallbackTitle)
        .vocalisFont(.bodyEmphasized)
        .vocalisForeground(.statusError)
      Text(verbatim: strings.fallbackBody)
        .vocalisFont(.callout)
        .vocalisForeground(.textPrimary)
      VocalisButton(.filled) {
        Task { await viewModel.retry() }
      } label: {
        Text(verbatim: strings.retryAction)
      }
      .accessibilityHint(Text(verbatim: strings.retryHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.speakRetry)
    }
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.speakFallback)
  }
}
