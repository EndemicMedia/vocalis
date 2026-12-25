import Testing

@testable import VocalisFeatures

@MainActor
@Suite("Say a phrase")
struct TalkPhrasesTests {
  @Test func everyFavouriteIsListed() {
    let favourites = (1...8).map { TalkPhrase(id: "\($0)", text: "Phrase \($0)") }
    let shown = TalkScreen.phrases(in: .favourites, favourites: favourites, strings: TalkStrings())
    #expect(shown.count == 8)
  }
}
