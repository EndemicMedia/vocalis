import SwiftUI
import VocalisDesignSystem

/// Shares one sentence through the system share sheet. The text goes only to
/// the app the user picks; Vocalis sends nothing itself.
struct ShareSentenceButton: View {
  let text: String
  let identifier: String
  let strings: TalkStrings

  var body: some View {
    ShareLink(item: text) {
      Label {
        Text(verbatim: strings("Share", "Compartilhar"))
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: "square.and.arrow.up").accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget()
    }
    .accessibilityHint(
      Text(
        verbatim: strings(
          "Sends this sentence to another app that you choose.",
          "Envia esta frase para outro app que você escolher.")
      )
    )
    .accessibilityIdentifier(identifier)
  }
}
