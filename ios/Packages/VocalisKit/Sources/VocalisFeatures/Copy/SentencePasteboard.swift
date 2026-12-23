import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
  import UIKit
#elseif canImport(AppKit)
  import AppKit
#endif

/// Where a copied sentence goes. Injected through the environment so tests can
/// record what was written without touching the system pasteboard, which
/// raises the paste prompt when read.
public protocol SentencePasteboard: Sendable {
  /// Puts exactly `text` on the pasteboard.
  @MainActor func write(_ text: String)
}

/// The system pasteboard, limited to this device: a sentence is never offered
/// to Universal Clipboard (`docs/vocalis-ipad/20-ui-specification.md`).
public struct SystemSentencePasteboard: SentencePasteboard {
  public init() {}

  @MainActor
  public func write(_ text: String) {
    #if canImport(UIKit)
      UIPasteboard.general.setItems(
        [[UTType.utf8PlainText.identifier: text]], options: [.localOnly: true])
    #elseif canImport(AppKit)
      NSPasteboard.general.prepareForNewContents(with: .currentHostOnly)
      NSPasteboard.general.setString(text, forType: .string)
    #endif
  }
}

private struct SentencePasteboardKey: EnvironmentKey {
  static let defaultValue: any SentencePasteboard = SystemSentencePasteboard()
}

extension EnvironmentValues {
  /// Pasteboard the Copy actions write to.
  public var sentencePasteboard: any SentencePasteboard {
    get { self[SentencePasteboardKey.self] }
    set { self[SentencePasteboardKey.self] = newValue }
  }
}
