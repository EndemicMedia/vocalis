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
}
