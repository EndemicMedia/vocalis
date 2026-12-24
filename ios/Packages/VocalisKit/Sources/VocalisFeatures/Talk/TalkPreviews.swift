#if DEBUG
  import SwiftUI
  import VocalisContracts
  import VocalisConversation

  /// Silent speech for previews: a preview needs no voice.
  private actor PreviewTTS: TTSService {
    nonisolated var origin: ServiceOrigin { .fake }
    var speakingState: TTSSpeakingState { .idle }
    func speak(_ utterance: TTSUtterance) async throws(TTSError) {
      try? await Task.sleep(for: .seconds(2))
    }
    func stop() async {}
    func replay() async throws(TTSError) {}
  }

  @MainActor
  private func previewStore(style: AnsweringStyle?) -> TalkStore {
    TalkStore(
      settings: ConversationSettings(answeringStyle: style),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(rewrites: ["Could I have some water, please?"]),
        tts: PreviewTTS(),
        speechInput: ScriptedSpeechInput(transcripts: [TalkTranscript(text: "water want")]),
        insight: FixedTalkInsight(readings: [
          TalkReading(kind: .tone, value: .neutral, isProbable: true),
          TalkReading(kind: .style, value: .casual),
        ])))
  }

  #Preview("Talk, first time") {
    TalkScreen(store: previewStore(style: nil))
  }

  #Preview("Talk, Portuguese") {
    TalkScreen(
      store: previewStore(style: .iSayIt), strings: TalkStrings(localeIdentifier: "pt-BR"))
  }
#endif
