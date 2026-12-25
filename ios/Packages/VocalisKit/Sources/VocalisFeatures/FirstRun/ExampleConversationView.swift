import SwiftUI
import VocalisDesignSystem

/// "See an example": a scripted conversation that moves only on Next. It uses
/// no microphone and no model and holds no repository, so it saves nothing.
struct ExampleConversationView: View {
  let strings: SetupStrings
  let onClose: @MainActor () -> Void

  @State private var index = 0

  private struct Moment {
    let who: String
    let line: String
  }

  private var moments: [Moment] {
    let other = strings("Someone says", "Alguém diz")
    let you = strings("You answer", "Você responde")
    return [
      Moment(
        who: other,
        line: strings("Would Friday work for the visit?", "Sexta-feira serve para a visita?")),
      Moment(who: you, line: strings("friday afternoon", "sexta tarde")),
      Moment(
        who: strings("Vocalis offers", "O Vocalis sugere"),
        line: strings("Friday afternoon works for me.", "Sexta à tarde está bom para mim.")),
      Moment(
        who: other, line: strings("Great, see you then.", "Ótimo, até lá.")),
    ]
  }

  var body: some View {
    let isLast = index == moments.count - 1
    VStack(spacing: VocalisSpacing.m) {
      Text(verbatim: strings("Example", "Exemplo"))
        .vocalisFont(.headline)
        .vocalisForeground(.textSecondary)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("firstrun-example")
      Text(verbatim: moments[index].who)
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
      Text(verbatim: moments[index].line)
        .vocalisFont(.communication)
        .vocalisForeground(.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("firstrun-example-line")
      VocalisButton(.filled, size: .large) {
        if isLast { onClose() } else { index += 1 }
      } label: {
        Text(
          verbatim: isLast ? strings("Go to Talk", "Ir para Conversar") : strings("Next", "Próximo")
        )
      }
      .accessibilityIdentifier("firstrun-example-next")
      if !isLast {
        VocalisButton(.text, size: .small, action: onClose) {
          Text(verbatim: strings("Close the example", "Fechar o exemplo"))
        }
        .accessibilityIdentifier("firstrun-example-close")
      }
    }
  }
}
