import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Output card: the spoken text in large readable type, the speaking state as
/// icon plus text, and stop and replay controls (V3-T04, FR-056, FR-058,
/// FR-059).
///
/// Holds an ``OutputCardViewModel`` that depends only on the frozen
/// ``TTSService`` protocol; no `AVSpeechSynthesizer`, AVFoundation/AVFAudio or
/// concrete adapter type is visible here (NFR-043, NFR-044). Callers build it
/// with a service or a view model:
///
///     OutputCardView(ttsService: ttsService)
///
/// The text always stays on the card, also while speaking and after a
/// failure, and the card fills the space it is given so it works in portrait,
/// landscape and Stage Manager windows (FR-059, NFR-041). Text follows
/// Dynamic Type without truncation: the reading area scrolls when the largest
/// accessibility size does not fit. Every control is at least 56 pt and
/// carries a stable identifier from ``OutputCardAccessibilityID`` for
/// E2E-03.
public struct OutputCardView: View {
  @State private var viewModel: OutputCardViewModel

  private let strings: OutputCardStrings

  /// Creates the card around `viewModel`.
  public init(
    viewModel: OutputCardViewModel,
    strings: OutputCardStrings = OutputCardStrings()
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
  }

  /// Creates the card with a view model over `ttsService`.
  public init(
    ttsService: any TTSService,
    strings: OutputCardStrings = OutputCardStrings()
  ) {
    self.init(
      viewModel: OutputCardViewModel(ttsService: ttsService), strings: strings)
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      header
      spokenText
      if let failure = viewModel.failure {
        errorText(failure)
      }
      controls
    }
    .vocalisPadding(VocalisSpacing.l)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .vocalisBackground(.surface)
    .overlay(
      RoundedRectangle(cornerRadius: VocalisRadius.large, style: .continuous)
        .stroke(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
    )
    .vocalisCornerRadius(VocalisRadius.large)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(OutputCardAccessibilityID.card)
    .accessibilityLabel(Text(verbatim: strings.cardLabel))
    .onChange(of: viewModel.stateChangeCount) { _, _ in
      guard
        let announcement = strings.announcement(
          for: viewModel.speakingState, hasText: viewModel.hasDisplayedText)
      else {
        return
      }
      AccessibilityNotification.Announcement(announcement).post()
    }
  }

  // MARK: Header and status

  private var header: some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .firstTextBaseline, spacing: VocalisSpacing.s) {
        title
        Spacer(minLength: VocalisSpacing.s)
        status
      }
      VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
        title
        status
      }
    }
  }

  private var title: some View {
    Text(verbatim: strings.title)
      .vocalisFont(.headline)
      .vocalisForeground(.textPrimary)
      .fixedSize(horizontal: false, vertical: true)
  }

  private var status: some View {
    Label {
      Text(verbatim: statusText)
    } icon: {
      Image(systemName: statusSymbolName)
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(statusColor)
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: statusText))
    .accessibilityIdentifier(OutputCardAccessibilityID.status)
  }

  private var statusText: String {
    strings.statusText(for: viewModel.speakingState, hasText: viewModel.hasDisplayedText)
  }

  private var statusSymbolName: String {
    strings.statusSymbolName(
      for: viewModel.speakingState, hasText: viewModel.hasDisplayedText)
  }

  private var statusColor: VocalisColor {
    switch viewModel.speakingState {
    case .speaking:
      return .primary
    case .failed:
      return .statusError
    case .idle:
      return .textSecondary
    }
  }

  // MARK: Spoken text

  /// The reading area. It fills the card; when the text does not fit (largest
  /// Dynamic Type sizes in a short window) it scrolls instead of truncating,
  /// so the whole utterance stays readable.
  private var spokenText: some View {
    ViewThatFits(in: .vertical) {
      textContent
      ScrollView {
        textContent
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .frame(minHeight: VocalisSpacing.xxl)
  }

  private var textContent: some View {
    Text(verbatim: viewModel.displayedText ?? strings.emptyPrompt)
      .vocalisFont(viewModel.hasDisplayedText ? .communication : .body)
      .vocalisForeground(viewModel.hasDisplayedText ? .textPrimary : .textSecondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .fixedSize(horizontal: false, vertical: true)
      .textSelection(.enabled)
      .accessibilityIdentifier(OutputCardAccessibilityID.text)
  }

  // MARK: Errors

  private func errorText(_ error: TTSError) -> some View {
    Label {
      Text(verbatim: strings.errorText(for: error))
    } icon: {
      Image(systemName: "exclamationmark.triangle.fill")
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(.statusError)
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.errorText(for: error)))
    .accessibilityIdentifier(OutputCardAccessibilityID.error)
  }

  // MARK: Controls

  private var controls: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.m) {
        stopButton
        replayButton
        copyButton
      }
      VStack(spacing: VocalisSpacing.s) {
        stopButton
        replayButton
        copyButton
      }
    }
  }

  @ViewBuilder private var copyButton: some View {
    if let text = viewModel.displayedText {
      CopySentenceButton(text: text, identifier: "output-copy", isPrimarySize: true)
        .buttonStyle(.bordered)
    }
  }

  private var stopButton: some View {
    Button {
      Task { await viewModel.stop() }
    } label: {
      Label {
        Text(verbatim: strings.stopAction)
      } icon: {
        Image(systemName: "stop.fill")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.borderedProminent)
    .disabled(!viewModel.canStop)
    .accessibilityLabel(Text(verbatim: strings.stopAction))
    .accessibilityHint(Text(verbatim: strings.stopHint))
    .accessibilityIdentifier(OutputCardAccessibilityID.stop)
  }

  private var replayButton: some View {
    Button {
      Task { await viewModel.replay() }
    } label: {
      Label {
        Text(verbatim: strings.replayAction(for: viewModel.speakingState))
      } icon: {
        Image(systemName: "arrow.clockwise")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .disabled(!viewModel.canReplay)
    .accessibilityLabel(Text(verbatim: strings.replayAction(for: viewModel.speakingState)))
    .accessibilityHint(Text(verbatim: strings.replayHint(for: viewModel.speakingState)))
    .accessibilityIdentifier(OutputCardAccessibilityID.replay)
  }
}
