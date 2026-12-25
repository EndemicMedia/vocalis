import Testing

@testable import VocalisFeatures

/// D8: the user's own words are on screen, with their own Speak, whatever is large.
@Suite("Focus wordings")
struct FocusWordingsTests {
  @Test(arguments: 0...3, [false, true])
  func ownWordsAndEveryRewriteAreOfferedOnce(count: Int, showsOwn: Bool) {
    let wordings = FocusWordings(rewriteCount: count, showsOwn: showsOwn)
    let shown = [wordings.large] + wordings.others
    #expect(shown.count == count + 1)
    #expect(Set(shown) == Set([nil] + (0..<count).map { $0 }))
  }

  @Test func theFirstRewriteIsLargeUntilSwapped() {
    #expect(FocusWordings(rewriteCount: 2, showsOwn: false).large == 0)
    #expect(FocusWordings(rewriteCount: 2, showsOwn: true).large == nil)
    #expect(FocusWordings(rewriteCount: 0, showsOwn: false).large == nil)
  }
}
