import SwiftUI
import VocalisConversation
import VocalisDesignSystem

/// The microphone is on: what to say about it and how to turn it off. Shown
/// wherever the Talk status is out of sight (`20` section 6.2.2, session
/// capsule).
public struct ListeningNotice {
  public var title: String
  public var pauseTitle: String
  public var pause: @MainActor () -> Void

  public init(title: String, pauseTitle: String, pause: @escaping @MainActor () -> Void) {
    self.title = title
    self.pauseTitle = pauseTitle
    self.pause = pause
  }
}

extension TalkStore {
  /// `nil` while nothing uses the microphone.
  public func listeningNotice(
    talkStrings: TalkStrings = TalkStrings(), canvasStrings: CanvasStrings = CanvasStrings()
  ) -> ListeningNotice? {
    guard session.microphone != .off || isMicrophoneOn else { return nil }
    let state: HearingState =
      session.microphone == .answerOnly ? .listeningToYou : .listening
    return ListeningNotice(
      title: canvasStrings.hearingTitle(state),
      pauseTitle: talkStrings("Pause listening", "Pausar a escuta"),
      pause: { [weak self] in self?.pauseMicrophone() })
  }
}

struct ListeningCapsule: View {
  let notice: ListeningNotice
  /// Goes back to Talk; `nil` where that is not possible.
  var onOpen: (@MainActor () -> Void)?

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.s) { content }
      VStack(spacing: VocalisSpacing.xs) { content }
    }
    .vocalisPadding(VocalisSpacing.xs)
    .vocalisSurface(.control, in: RoundedRectangle(cornerRadius: VocalisRadius.panel))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("session-capsule")
  }

  @ViewBuilder
  private var content: some View {
    VocalisButton(.text, action: { onOpen?() }) {
      TalkLabel(title: notice.title, symbol: "ear")
    }
    .disabled(onOpen == nil)
    .accessibilityIdentifier("session-capsule-open")
    VocalisButton(.plain, action: notice.pause) {
      TalkLabel(title: notice.pauseTitle, symbol: "pause.fill")
    }
    .accessibilityIdentifier("session-capsule-pause")
  }
}
