import Testing
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport

@Suite("Urgent board")
@MainActor
struct UrgentBoardModelTests {
  @Test func showsThePhrasesOfTheLanguage() async {
    let model = UrgentBoardModel(
      provider: FakeUrgentPhraseProvider(), ttsService: nil, language: .english)
    await model.load()
    #expect(model.hasLoaded)
    #expect(!model.phrases.isEmpty)
    #expect(model.phrases.count <= UrgentBoardModel.tileLimit)
    #expect(model.phrases.allSatisfy { $0.language == .english })
  }

  @Test func withNoSpeechServiceATapSaysSo() async throws {
    let model = UrgentBoardModel(
      provider: FakeUrgentPhraseProvider(), ttsService: nil, language: .english)
    await model.load()
    await model.speak(try #require(model.phrases.first))
    #expect(model.hasFailed)
    #expect(model.speakingID == nil)
  }

  @Test func followsThePreferredLanguage() {
    #expect(UrgentBoardModel.language(preferred: ["pt-BR"]) == .brazilianPortuguese)
    #expect(UrgentBoardModel.language(preferred: ["de-DE"]) == .english)
    #expect(UrgentBoardModel.language(preferred: []) == .english)
  }
}
