import SwiftUI
import VocalisDesignSystem

/// The half that faces the other person: upside down to the user, nothing to
/// touch, one VoiceOver element, never scrolls.
struct PartnerPanel: View {
  let model: PartnerPanelModel
  let strings: TalkStrings

  var body: some View {
    VStack(spacing: VocalisSpacing.s) {
      sentence
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      words(footer, .caption)
        .fixedSize(horizontal: false, vertical: true)
    }
    .vocalisPadding(VocalisSpacing.l)
    .vocalisBackground(.surface)
    .rotationEffect(.degrees(180))
    .allowsHitTesting(false)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(strings("Shown to the other person", "Mostrado à outra pessoa"))
    .accessibilityValue(model.text(strings) ?? footer)
    .accessibilityIdentifier(TalkAccessibilityID.partnerText)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TalkAccessibilityID.partnerPanel)
  }

  private var footer: String { PartnerPanelModel.footer(strings) }

  @ViewBuilder
  private var sentence: some View {
    if let text = model.text(strings) {
      ViewThatFits(in: .vertical) {
        whole(text, .display)
        whole(text, .largeTitle)
        whole(text, .title)
        // The smallest size shrinks further rather than cut a sentence.
        words(text, .communication).minimumScaleFactor(0.4)
      }
      .vocalisAnimation(.standard, value: text)
    } else {
      Color.clear
    }
  }

  private func whole(_ text: String, _ token: VocalisTypography) -> some View {
    words(text, token).fixedSize(horizontal: false, vertical: true)
  }

  private func words(_ text: String, _ token: VocalisTypography) -> some View {
    Text(verbatim: text)
      .vocalisFont(token)
      .vocalisForeground(.textPrimary)
      .multilineTextAlignment(.center)
      .contentTransition(.opacity)
  }
}
