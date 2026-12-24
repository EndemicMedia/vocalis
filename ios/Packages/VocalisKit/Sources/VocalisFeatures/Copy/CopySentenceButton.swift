import SwiftUI
import VocalisDesignSystem

/// Strings of the Copy action, in the shipped locales (en and pt-BR).
///
/// They live here until they move to the shared string tables of
/// `VocalisDesignSystem`.
public struct CopySentenceStrings: Sendable {
  public let copyAction: String
  public let copiedLabel: String
  public let copyHint: String

  /// Creates the strings for `localeIdentifier`. `nil` follows the system's
  /// preferred languages.
  public init(localeIdentifier: String? = nil) {
    let identifier = localeIdentifier ?? Locale.preferredLanguages.first ?? "en"
    if identifier.lowercased().hasPrefix("pt") {
      copyAction = "Copiar"
      copiedLabel = "Copiado"
      copyHint = "Copia esta frase para você colar em outro app."
    } else {
      copyAction = "Copy"
      copiedLabel = "Copied"
      copyHint = "Copies this sentence so you can paste it into another app."
    }
  }
}

/// Copies one sentence, then says "Copied" in text, symbol and VoiceOver
/// announcement. It never speaks the sentence.
///
/// The caller picks the button style.
struct CopySentenceButton: View {
  @Environment(\.sentencePasteboard) private var pasteboard
  @State private var copyCount = 0
  @State private var isShowingCopied = false

  private let text: String
  private let identifier: String
  private let strings: CopySentenceStrings
  private let isPrimarySize: Bool
  private let onCopy: @MainActor () -> Void

  init(
    text: String,
    identifier: String,
    strings: CopySentenceStrings = CopySentenceStrings(),
    isPrimarySize: Bool = false,
    onCopy: @escaping @MainActor () -> Void = {}
  ) {
    self.onCopy = onCopy
    self.text = text
    self.identifier = identifier
    self.strings = strings
    self.isPrimarySize = isPrimarySize
  }

  var body: some View {
    Button {
      pasteboard.write(text)
      onCopy()
      copyCount += 1
      isShowingCopied = true
      AccessibilityNotification.Announcement(strings.copiedLabel).post()
    } label: {
      Label {
        Text(verbatim: label)
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: isShowingCopied ? "checkmark" : "doc.on.doc")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget(primary: isPrimarySize)
    }
    .accessibilityLabel(Text(verbatim: label))
    .accessibilityHint(Text(verbatim: strings.copyHint))
    .accessibilityIdentifier(identifier)
    .onChange(of: text) { _, _ in isShowingCopied = false }
    // "Copied" goes back to "Copy", so it never claims that an older copy is
    // still on the pasteboard for long.
    .task(id: copyCount) {
      guard copyCount > 0 else { return }
      try? await Task.sleep(for: .seconds(5))
      if !Task.isCancelled {
        isShowingCopied = false
      }
    }
  }

  private var label: String {
    isShowingCopied ? strings.copiedLabel : strings.copyAction
  }
}
