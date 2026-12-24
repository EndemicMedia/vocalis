import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("UI test Talk launch configuration")
struct UITestTalkConfigurationTests {
  @Test func emptyEnvironmentScriptsNothing() {
    let configuration = UITestTalkConfiguration(environment: [:])
    #expect(configuration.heardLines.isEmpty)
    #expect(configuration.reading == .unclear)
    #expect(!configuration.showsFirstRun)
    #expect(configuration.answeringStyle == .vocalisSpeaks)
  }

  @Test func heardLinesAreSplitAndTrimmed() {
    let configuration = UITestTalkConfiguration(environment: [
      UITestTalkConfiguration.heardKey: " Hello | Do you want water? ||"
    ])
    #expect(configuration.heardLines == ["Hello", "Do you want water?"])
  }

  @Test func tenseReadingAsksAboutTheLastLineWithANegativeTone() {
    let configuration = UITestTalkConfiguration(environment: [
      UITestTalkConfiguration.heardKey: "Hello|Answer me now",
      UITestTalkConfiguration.readingKey: "tense",
    ])
    #expect(configuration.reading.tone == .negative)
    #expect(configuration.reading.askedIndex == 1)
    #expect(configuration.reading.toneLineIndex == 1)
  }

  @Test func firstRunAndAnswerKeysSelectTheirModes() {
    let configuration = UITestTalkConfiguration(environment: [
      UITestTalkConfiguration.firstRunKey: "1",
      UITestTalkConfiguration.answerKey: "myself",
    ])
    #expect(configuration.showsFirstRun)
    #expect(configuration.answeringStyle == .iSayIt)
  }
}
