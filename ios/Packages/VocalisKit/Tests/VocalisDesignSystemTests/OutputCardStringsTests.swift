import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

/// Key coverage and mapping tests of the output card strings (V3-T04).
/// The shell key-coverage tests already require every
/// ``OutputCardStringKey/all`` entry in both locales; these tests pin the
/// card-specific lookups and the content-free error texts.
@Suite("OutputCardStrings")
struct OutputCardStringsTests {
  static let locales = ["en", "pt-BR"]

  @Test(arguments: locales)
  func everyOutputKeyResolvesToNonEmptyText(locale: String) {
    let strings = OutputCardStrings(localeIdentifier: locale)
    for key in OutputCardStringKey.all {
      let text = strings.string(key)
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(text != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) cannot resolve \(key)")
    }
  }

  @Test func outputKeysAreUniqueAndPartOfShellKeys() {
    #expect(Set(OutputCardStringKey.all).count == OutputCardStringKey.all.count)
    #expect(Set(ShellStringKey.all).isSuperset(of: OutputCardStringKey.all))
  }

  @Test func portugueseDiffersFromEnglish() {
    let english = OutputCardStrings(localeIdentifier: "en")
    let portuguese = OutputCardStrings(localeIdentifier: "pt-BR")
    #expect(english.title == "Output")
    #expect(portuguese.title == "Saída")
    #expect(english.stopAction == "Stop")
    #expect(portuguese.stopAction == "Parar")
    for key in OutputCardStringKey.all {
      #expect(
        english.string(key) != portuguese.string(key),
        "\(key) is identical in en and pt-BR")
    }
  }

  @Test func statusTextFollowsStateAndTextPresence() {
    let strings = OutputCardStrings(localeIdentifier: "en")
    #expect(strings.statusText(for: .idle, hasText: false) == strings.readyStatus)
    #expect(strings.statusText(for: .idle, hasText: true) == strings.pausedStatus)
    #expect(strings.statusText(for: .speaking, hasText: true) == strings.speakingStatus)
    #expect(
      strings.statusText(for: .failed(.synthesisFailed), hasText: true)
        == strings.failedStatus)
  }

  @Test func statusSymbolsAreDistinctAndNeverEmpty() {
    let strings = OutputCardStrings(localeIdentifier: "en")
    let symbols: [String] = [
      strings.statusSymbolName(for: .idle, hasText: false),
      strings.statusSymbolName(for: .idle, hasText: true),
      strings.statusSymbolName(for: .speaking, hasText: true),
      strings.statusSymbolName(for: .failed(.synthesisFailed), hasText: true),
    ]
    #expect(symbols.allSatisfy { !$0.isEmpty })
    #expect(Set(symbols).count == symbols.count)
  }

  @Test func replayControlBecomesRetryAfterFailure() {
    let strings = OutputCardStrings(localeIdentifier: "en")
    #expect(strings.replayAction(for: .idle) == strings.replayAction)
    #expect(strings.replayAction(for: .speaking) == strings.replayAction)
    #expect(strings.replayAction(for: .failed(.voiceUnavailable)) == strings.retryAction)
    #expect(strings.replayHint(for: .idle) == strings.replayHint)
    #expect(strings.replayHint(for: .failed(.voiceUnavailable)) == strings.retryHint)
  }

  @Test func announcementsCoverPausedAndFailures() {
    let strings = OutputCardStrings(localeIdentifier: "en")
    #expect(strings.announcement(for: .idle, hasText: false) == nil)
    #expect(strings.announcement(for: .idle, hasText: true) == strings.pausedStatus)
    #expect(strings.announcement(for: .speaking, hasText: true) == strings.speakingStatus)
    let failure = strings.announcement(for: .failed(.synthesisFailed), hasText: true)
    #expect(failure?.contains(strings.failedStatus) == true)
    #expect(failure?.contains(strings.errorText(for: .synthesisFailed)) == true)
    // The same failure twice still produces the same full announcement; the
    // view re-posts it because the view model counts every application.
    #expect(
      strings.announcement(for: .failed(.synthesisFailed), hasText: true) == failure)
  }

  @Test(arguments: locales)
  func everyTTSErrorHasContentFreeText(locale: String) {
    let strings = OutputCardStrings(localeIdentifier: locale)
    let errors: [TTSError] = [
      .emptyText,
      .textTooLong(limit: ContentLimits.maximumTextLength),
      .invalidRate,
      .invalidPitch,
      .nothingToReplay,
      .voiceUnavailable,
      .synthesisFailed,
      .audioUnavailable,
    ]
    var texts: [String] = []
    for error in errors {
      let text = strings.errorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("output.error."))
      texts.append(text)
    }
    #expect(Set(texts).count == errors.count)
  }
}

@Suite("OutputCardAccessibilityID")
struct OutputCardAccessibilityIDTests {
  @Test func identifiersAreStable() {
    #expect(OutputCardAccessibilityID.card == "output-card")
    #expect(OutputCardAccessibilityID.status == "output-status")
    #expect(OutputCardAccessibilityID.text == "output-text")
    #expect(OutputCardAccessibilityID.error == "output-error")
    #expect(OutputCardAccessibilityID.stop == "output-stop")
    #expect(OutputCardAccessibilityID.replay == "output-replay")
  }

  @Test func identifiersAreUniqueAndDisjointFromOtherScreens() {
    let output: [String] = [
      OutputCardAccessibilityID.card, OutputCardAccessibilityID.status,
      OutputCardAccessibilityID.text, OutputCardAccessibilityID.error,
      OutputCardAccessibilityID.stop, OutputCardAccessibilityID.replay,
    ]
    let shell = AppDestination.allCases.flatMap {
      [ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0)]
    }
    let phrases: [String] = [
      PhrasesAccessibilityID.search, PhrasesAccessibilityID.add, PhrasesAccessibilityID.list,
      PhrasesAccessibilityID.emptyState, PhrasesAccessibilityID.formSave,
    ]
    let history: [String] = [
      HistoryAccessibilityID.search, HistoryAccessibilityID.list,
      HistoryAccessibilityID.clearAction, HistoryAccessibilityID.settingsToggle,
    ]
    #expect(Set(output).count == output.count)
    #expect(Set(shell).isDisjoint(with: output))
    #expect(Set(phrases).isDisjoint(with: output))
    #expect(Set(history).isDisjoint(with: output))
    #expect(output.allSatisfy { $0.hasPrefix("output-") })
  }
}
