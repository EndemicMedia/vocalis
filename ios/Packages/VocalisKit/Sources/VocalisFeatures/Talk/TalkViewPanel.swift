import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// One radio row of the View panel (`20` section 6.2.15).
struct TalkViewRow: Equatable {
  /// Each half of Face to face needs this height.
  static let minimumHalfHeight = 300.0

  let view: TalkView
  let title: String
  let sentence: String
  /// Why the row is disabled; `nil` when the view fits the window.
  let unavailableReason: String?

  init(view: TalkView, size: CGSize, strings: TalkStrings) {
    self.view = view
    unavailableReason = Self.reason(view, size: size, strings: strings)
    switch view {
    case .full:
      title = strings("Full", "Completa")
      sentence = strings(
        "Everything: what was said, what they asked, your answer.",
        "Tudo: o que foi dito, o que perguntaram, a sua resposta.")
    case .focus:
      title = strings("Focus", "Foco")
      sentence = strings(
        "One sentence at a time, very large.", "Uma frase de cada vez, bem grande.")
    case .faceToFace:
      title = strings("Face to face", "Frente a frente")
      sentence = strings(
        "The iPad lies between you. The far half faces the other person.",
        "O iPad fica entre vocês. A metade de lá fica virada para a outra pessoa.")
    }
  }

  static func fitsFaceToFace(_ size: CGSize) -> Bool {
    size.width >= CanvasMetrics.railMinimumWidth && size.height >= 2 * minimumHalfHeight
  }

  private static func reason(_ view: TalkView, size: CGSize, strings: TalkStrings) -> String? {
    guard view == .faceToFace else { return nil }
    if size.width < CanvasMetrics.railMinimumWidth {
      return strings("Needs a wider window", "Precisa de uma janela mais larga")
    }
    if size.height < 2 * minimumHalfHeight {
      return strings("Needs a taller window", "Precisa de uma janela mais alta")
    }
    return nil
  }
}

extension TalkScreen {
  private func viewRows(in size: CGSize) -> [TalkViewRow] {
    TalkView.allCases.map { TalkViewRow(view: $0, size: size, strings: strings) }
  }

  func viewPanel(in size: CGSize) -> some View {
    panelBox(TalkAccessibilityID.viewPanel) {
      panelTitle(strings("View", "Vista"), of: .view)
      ForEach(viewRows(in: size), id: \.view) { viewRadio($0) }
      button(strings("Close", "Fechar"), "xmark", kind: .text, id: "panel-close") { panel = nil }
        .keyboardShortcut(.cancelAction)
    }
  }

  private func viewRadio(_ row: TalkViewRow) -> some View {
    let isOn = store.view == row.view
    let title = [row.title, row.sentence, row.unavailableReason]
      .compactMap { $0 }.joined(separator: "\n")
    return VocalisButton(.plain, size: .large, action: { store.view = row.view }) {
      TalkLabel(title: title, symbol: isOn ? "largecircle.fill.circle" : "circle")
    }
    .frame(minHeight: 88)
    .disabled(row.unavailableReason != nil)
    .accessibilityIdentifier(TalkAccessibilityID.viewOption(row.view.rawValue))
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }

  /// Command-Option-1, 2, 3, whether or not the panel is open. The buttons
  /// draw nothing: a hidden title still fails the contrast audit.
  func viewShortcuts(in size: CGSize) -> some View {
    ZStack {
      ForEach(Array(viewRows(in: size).enumerated()), id: \.element.view) { index, row in
        Button {
          store.view = row.view
        } label: {
          Color.clear.frame(width: 0, height: 0)
        }
        .keyboardShortcut(
          KeyEquivalent(Character("\(index + 1)")), modifiers: [.command, .option]
        )
        .disabled(row.unavailableReason != nil)
        .accessibilityHidden(true)
      }
    }
  }
}
