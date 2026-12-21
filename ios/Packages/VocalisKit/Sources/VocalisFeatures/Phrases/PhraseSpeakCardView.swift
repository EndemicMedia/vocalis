import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Output card presented when a phrase is tapped: the spoken text, the
/// speaking state with stop and replay/retry, a voice-availability notice and
/// an explicit error fallback (V3-T05, FR-056, FR-058, FR-097).
///
/// Depends only on ``PhraseSpeakViewModel``, which is built over the frozen
/// ``TTSService`` and ``TTSVoiceCatalog`` protocols (NFR-043, NFR-044). The
/// spoken text is always visible, also after a failure, and the fallback adds
/// a plain-language message plus a retry action on top of the card's own
/// error text, so a failed speak never leaves a blank screen (NFR-034).
///
/// All controls use the stable identifiers from ``PhrasesAccessibilityID``
/// (sheet, done, voice notice, fallback, retry) and the card's own
/// ``OutputCardAccessibilityID`` identifiers for E2E-03.
public struct PhraseSpeakCardView: View {
  @Environment(\.dismiss) private var dismiss

  @State private var viewModel: PhraseSpeakViewModel

  private let strings: PhraseSpeakStrings
  private let outputStrings: OutputCardStrings

  /// Creates the card around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Speak pipeline whose card is shown.
  ///   - strings: Phrase-speak string source. Defaults to the system language.
  ///   - outputStrings: Output card string source. Defaults to the system
  ///     language.
  public init(
    viewModel: PhraseSpeakViewModel,
    strings: PhraseSpeakStrings = PhraseSpeakStrings(),
    outputStrings: OutputCardStrings = OutputCardStrings()
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.outputStrings = outputStrings
  }

  public var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        if let voiceNotice = viewModel.voiceNotice {
          voiceNoticeBanner(voiceNotice)
        }
        OutputCardView(viewModel: viewModel.outputCard, strings: outputStrings)
        if viewModel.failure != nil {
          fallbackBanner
        }
      }
      .vocalisBackground(.background)
      .navigationTitle(Text(verbatim: strings.title))
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button {
            Task {
              await viewModel.stop()
              dismiss()
            }
          } label: {
            Text(verbatim: strings.doneAction)
              .vocalisTouchTarget()
          }
          .accessibilityHint(Text(verbatim: strings.closeHint))
          .accessibilityIdentifier(PhrasesAccessibilityID.speakDone)
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(PhrasesAccessibilityID.speakSheet)
    }
  }

  // MARK: Voice notice

  /// Explains a missing language voice and names the fallback, so a
  /// different-sounding voice is never a silent surprise (FR-058).
  private func voiceNoticeBanner(_ notice: PhraseVoiceNotice) -> some View {
    let text = voiceNoticeText(notice)
    return Label {
      Text(verbatim: text)
    } icon: {
      Image(systemName: "speaker.slash.fill")
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(.textSecondary)
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: text))
    .accessibilityIdentifier(PhrasesAccessibilityID.speakVoiceNotice)
  }

  private func voiceNoticeText(_ notice: PhraseVoiceNotice) -> String {
    switch notice {
    case .usingFallback(let language, let voiceName):
      return strings.voiceFallbackText(language: language, voiceName: voiceName)
    case .noVoiceAvailable(let language):
      return strings.noVoiceText(language: language)
    }
  }

  // MARK: Error fallback

  /// Plain-language fallback below the card. The card keeps showing the
  /// phrase text and its content-free error; this adds the retry that runs
  /// the whole pipeline again.
  private var fallbackBanner: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: strings.fallbackTitle)
        .vocalisFont(.bodyEmphasized)
        .vocalisForeground(.statusError)
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: strings.fallbackBody)
        .vocalisFont(.callout)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Button {
        Task { await viewModel.retry() }
      } label: {
        Text(verbatim: strings.retryAction)
          .vocalisFont(.bodyEmphasized)
          .vocalisTouchTarget(primary: true)
      }
      .buttonStyle(.borderedProminent)
      .accessibilityHint(Text(verbatim: strings.retryHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.speakRetry)
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.speakFallback)
  }
}
