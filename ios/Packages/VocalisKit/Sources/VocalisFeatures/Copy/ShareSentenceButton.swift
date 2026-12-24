import SwiftUI
import VocalisDesignSystem

/// Shares one sentence through the system share sheet. The text goes only to
/// the app the user picks; Vocalis sends nothing itself.
struct ShareSentenceButton: View {
  let text: String
  let identifier: String
  let isPortuguese: Bool

  var body: some View {
    ShareLink(item: text) {
      Label {
        Text(verbatim: isPortuguese ? "Compartilhar" : "Share")
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: "square.and.arrow.up").accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget()
    }
    .accessibilityHint(
      Text(
        verbatim: isPortuguese
          ? "Envia esta frase para outro app que você escolher."
          : "Sends this sentence to another app that you choose."
      )
    )
    .accessibilityIdentifier(identifier)
  }
}
