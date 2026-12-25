import SwiftUI
import VocalisDesignSystem

#if canImport(UIKit)
  import UIKit
#endif

/// Show large (`20-ui-specification.md`, section 6.4): one sentence fills the
/// canvas, for the other person to read or for the user to read and say.
///
/// A stage, not a sheet: the host lays it over the canvas and hides what is
/// below from assistive technology. The screen does not dim or lock while it
/// is open.
public struct ShowLargeView: View {
  private let text: String
  private let isSpeaking: Bool
  private let strings: UrgentStrings
  private let canvasStrings: CanvasStrings
  private let onSpeak: (@MainActor () -> Void)?
  private let onStop: @MainActor () -> Void
  private let onSaid: (@MainActor () -> Void)?
  private let onClose: @MainActor () -> Void

  @Environment(\.sentencePasteboard) private var pasteboard
  @State private var isCopied = false
  @AccessibilityFocusState private var isSentenceFocused: Bool
  @State private var wasIdleTimerDisabled = false

  /// - Parameters:
  ///   - onSpeak: Speaks `text`; `nil` leaves Speak out.
  ///   - onSaid: For the user's own answer, "I said it"; `nil` leaves it out.
  public init(
    text: String,
    isSpeaking: Bool = false,
    strings: UrgentStrings = UrgentStrings(),
    canvasStrings: CanvasStrings = CanvasStrings(),
    onSpeak: (@MainActor () -> Void)? = nil,
    onStop: @escaping @MainActor () -> Void = {},
    onSaid: (@MainActor () -> Void)? = nil,
    onClose: @escaping @MainActor () -> Void
  ) {
    self.text = text
    self.isSpeaking = isSpeaking
    self.strings = strings
    self.canvasStrings = canvasStrings
    self.onSpeak = onSpeak
    self.onStop = onStop
    self.onSaid = onSaid
    self.onClose = onClose
  }

  public var body: some View {
    VStack(spacing: VocalisSpacing.m) {
      HStack {
        Spacer()
        VocalisButton(.outline, action: onClose) {
          Label(strings.close, systemImage: "xmark")
        }
        .keyboardShortcut(.cancelAction)
        .accessibilityIdentifier(ShowLargeAccessibilityID.close)
        .accessibilitySortPriority(1)
      }
      // The sentence is read first.
      sentence
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilitySortPriority(2)
        .accessibilityFocused($isSentenceFocused)
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.m) { dock }
        VStack(spacing: VocalisSpacing.xs) { dock }
      }
    }
    .vocalisPadding(VocalisSpacing.l)
    .vocalisBackground(.background)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { onClose() }
    .accessibilityIdentifier(ShowLargeAccessibilityID.stage)
    .onAppear {
      keepScreenAwake(true)
      isSentenceFocused = true
    }
    .onDisappear { keepScreenAwake(false) }
  }

  /// `display` size while it fits, otherwise `largeTitle` that scrolls.
  private var sentence: some View {
    ViewThatFits(in: .vertical) {
      words(.display)
      ScrollView { words(.largeTitle) }
    }
  }

  private func words(_ token: VocalisTypography) -> some View {
    Text(verbatim: text)
      .vocalisFont(token)
      .vocalisForeground(.textPrimary)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity)
      .accessibilityIdentifier(ShowLargeAccessibilityID.text)
  }

  @ViewBuilder
  private var dock: some View {
    VocalisButton(.plain, size: .large, action: copy) {
      Label(
        canvasStrings.string(isCopied ? CanvasStringKey.copied : CanvasStringKey.copy),
        systemImage: isCopied ? "checkmark" : "doc.on.doc")
    }
    .accessibilityIdentifier(ShowLargeAccessibilityID.copy)
    if let onSpeak {
      VocalisButton(.filled, size: .large, action: onSpeak) {
        Label(canvasStrings.string(CanvasStringKey.speak), systemImage: "speaker.wave.2")
      }
      .accessibilityIdentifier(ShowLargeAccessibilityID.speak)
      VocalisButton(.stop, size: .large, isStopActive: isSpeaking, action: onStop) {
        Label(strings.stop, systemImage: "stop.fill")
      }
      .keyboardShortcut(".", modifiers: .command)
      .accessibilitySortPriority(isSpeaking ? 3 : 0)
      .accessibilityIdentifier(ShowLargeAccessibilityID.stop)
    }
    if let onSaid {
      VocalisButton(.outline, size: .large, action: onSaid) {
        Label(strings.iSaidIt, systemImage: "checkmark.circle")
      }
      .accessibilityIdentifier(ShowLargeAccessibilityID.said)
    }
  }

  private func copy() {
    pasteboard.write(text)
    isCopied = true
    AccessibilityNotification.Announcement(canvasStrings.string(CanvasStringKey.copied)).post()
  }

  private func keepScreenAwake(_ awake: Bool) {
    #if canImport(UIKit)
      if awake {
        wasIdleTimerDisabled = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
      } else {
        UIApplication.shared.isIdleTimerDisabled = wasIdleTimerDisabled
      }
    #endif
  }
}
