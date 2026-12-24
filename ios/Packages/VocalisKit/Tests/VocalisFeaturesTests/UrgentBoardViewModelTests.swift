import Testing
import VocalisContracts
import VocalisTestSupport

@testable import VocalisFeatures

@MainActor
@Suite("UrgentBoardViewModel")
struct UrgentBoardViewModelTests {
  private func makeViewModel(language: LanguageTag = .english) -> UrgentBoardViewModel {
    UrgentBoardViewModel(
      provider: FakeUrgentPhraseProvider(),
      ttsService: FakeTTSService(),
      voiceCatalog: FakeTTSVoiceCatalog(),
      language: language
    )
  }

  @Test(arguments: LanguageTag.mvpLanguages)
  func loadShowsAtMostSixPhrasesOfTheLanguage(language: LanguageTag) async {
    let viewModel = makeViewModel(language: language)
    await viewModel.load()

    #expect(viewModel.hasLoaded)
    #expect(!viewModel.phrases.isEmpty)
    #expect(viewModel.phrases.count <= UrgentBoardViewModel.maximumTiles)
    #expect(viewModel.phrases.allSatisfy { $0.language == language })
  }

  @Test func speakSendsTheExactTextAndRemembersIt() async throws {
    let viewModel = makeViewModel()
    await viewModel.load()
    let phrase = try #require(viewModel.phrases.first)

    await viewModel.speak(phrase)

    #expect(viewModel.lastSpoken == phrase)
    #expect(viewModel.speaker.displayedText == phrase.text)
  }

  @Test func withNoVoiceATapSaysSo() async throws {
    let tts = FakeTTSService()
    await tts.enqueueSpeakFailure(.audioUnavailable)
    let viewModel = UrgentBoardViewModel(
      provider: FakeUrgentPhraseProvider(), ttsService: tts,
      voiceCatalog: FakeTTSVoiceCatalog())
    await viewModel.load()

    await viewModel.speak(try #require(viewModel.phrases.first))

    #expect(viewModel.speaker.failure == .audioUnavailable)
    #expect(!viewModel.speaker.isSpeaking)
  }

  @Test func followsThePreferredLanguage() {
    #expect(UrgentBoardViewModel.language(preferred: ["pt-BR"]) == .brazilianPortuguese)
    #expect(UrgentBoardViewModel.language(preferred: ["de-DE"]) == .english)
    #expect(UrgentBoardViewModel.language(preferred: []) == .english)
  }
}
