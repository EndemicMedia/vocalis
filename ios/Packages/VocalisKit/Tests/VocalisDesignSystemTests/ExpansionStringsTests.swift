import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

/// Key coverage and mapping tests of the expansion strings and identifiers
/// (V4-T08). The shell key-coverage tests already require every
/// ``ExpansionStringKey/all`` entry in both locales; these tests pin the
/// screen-specific lookups and the content-free error texts.
@Suite("ExpansionStrings")
struct ExpansionStringsTests {
  static let locales = ["en", "pt-BR"]

  @Test(arguments: locales)
  func everyExpansionKeyResolvesToNonEmptyText(locale: String) {
    let strings = ExpansionStrings(localeIdentifier: locale)
    for key in ExpansionStringKey.all {
      let text = strings.string(key)
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(text != key, "\(locale) lacks \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) cannot resolve \(key)")
    }
  }

  @Test func expansionKeysAreUniqueAndPartOfShellKeys() {
    #expect(Set(ExpansionStringKey.all).count == ExpansionStringKey.all.count)
    #expect(Set(ShellStringKey.all).isSuperset(of: ExpansionStringKey.all))
  }

  @Test func portugueseDiffersFromEnglish() {
    let english = ExpansionStrings(localeIdentifier: "en")
    let portuguese = ExpansionStrings(localeIdentifier: "pt-BR")
    #expect(english.title == "Expand your text")
    #expect(portuguese.title == "Expandir seu texto")
    #expect(english.speakAction == "Speak")
    #expect(portuguese.speakAction == "Falar")
    for key in ExpansionStringKey.all {
      #expect(
        english.string(key) != portuguese.string(key),
        "\(key) is identical in en and pt-BR")
    }
  }

  @Test func candidateCountHandlesSingularAndPlural() {
    let english = ExpansionStrings(localeIdentifier: "en")
    #expect(english.candidateCount(1) == "1 suggestion")
    #expect(english.candidateCount(3) == "3 suggestions")
    let portuguese = ExpansionStrings(localeIdentifier: "pt-BR")
    #expect(portuguese.candidateCount(1) == "1 sugestão")
    #expect(portuguese.candidateCount(3) == "3 sugestões")
  }

  @Test func authorshipIsDistinctForGeneratedAndEdited() {
    let strings = ExpansionStrings(localeIdentifier: "en")
    let generated = Candidate(text: "Hello")
    let edited = Candidate(text: "Hello").edited(to: "Hello there")
    #expect(
      strings.authorshipLabel(for: generated) == strings.authorshipLabel(for: Candidate(text: "Hi"))
    )
    #expect(strings.authorshipLabel(for: generated) != strings.authorshipLabel(for: edited))
    #expect(
      strings.authorshipSymbolName(for: generated)
        != strings.authorshipSymbolName(for: edited))
    #expect(!strings.authorshipSymbolName(for: generated).isEmpty)
    #expect(!strings.authorshipSymbolName(for: edited).isEmpty)
  }

  @Test func replayControlBecomesRetryAfterFailure() {
    let strings = ExpansionStrings(localeIdentifier: "en")
    #expect(strings.replayAction(for: .idle) == strings.replaySpeakingAction)
    #expect(strings.replayAction(for: .speaking) == strings.replaySpeakingAction)
    #expect(
      strings.replayAction(for: .failed(.voiceUnavailable)) == strings.retrySpeakingAction)
    #expect(strings.replayHint(for: .idle) == strings.replaySpeakingHint)
    #expect(strings.replayHint(for: .failed(.voiceUnavailable)) == strings.retrySpeakingHint)
  }

  @Test(arguments: locales)
  func everyExpansionErrorHasContentFreeText(locale: String) {
    let strings = ExpansionStrings(localeIdentifier: locale)
    let errors: [ExpansionError] = [
      .emptyInput,
      .inputTooLong(limit: ContentLimits.maximumTextLength),
      .invalidConfiguration,
      .cancelled,
      .timedOut,
      .modelUnavailable,
      .generationFailed,
      .malformedOutput,
      .noCandidates,
      .guardrailRejected,
    ]
    var texts: [String] = []
    for error in errors {
      let text = strings.errorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("expansion.error."))
      texts.append(text)
    }
    #expect(Set(texts).count == errors.count)
  }

  @Test(arguments: locales)
  func everyRepositoryErrorHasContentFreeText(locale: String) {
    let strings = ExpansionStrings(localeIdentifier: locale)
    let version = DataSchemaVersion.initial
    let errors: [RepositoryError] = [
      .emptyText,
      .textTooLong(limit: ContentLimits.maximumTextLength),
      .emptyTag,
      .notFound(id: UUID()),
      .undoUnavailable,
      .schemaTooNew(stored: version.next, supported: version),
      .migrationFailed(from: version, to: version.next),
      .storeCorrupted,
      .storageFailure,
    ]
    var texts: [String] = []
    for error in errors {
      let text = strings.repositoryErrorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("expansion.repositoryError."))
      texts.append(text)
    }
    #expect(Set(texts).count == errors.count)
  }

  @Test func everyTTSErrorHasTextThroughTheOutputCardTable() {
    let strings = ExpansionStrings(localeIdentifier: "en")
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
    for error in errors {
      let text = strings.ttsErrorText(for: error)
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("output.error."))
    }
  }
}

@Suite("ExpansionAccessibilityID")
struct ExpansionAccessibilityIDTests {
  @Test func identifiersAreStable() {
    // The full E2E contract: every fixed identifier, pinned literally.
    let expected = [
      "expansion-screen",
      "expansion-input",
      "expansion-submit",
      "expansion-cancel",
      "expansion-retry",
      "expansion-regenerate",
      "expansion-fragment",
      "expansion-loading",
      "expansion-error",
      "expansion-partial",
      "expansion-empty-prompt",
      "expansion-empty-result",
      "expansion-candidates",
      "expansion-single-candidate",
      "expansion-speaking-status",
      "expansion-stop-speaking",
      "expansion-replay-speaking",
      "expansion-fallback",
      "expansion-fallback-speak",
      "expansion-save-feedback",
      "expansion-save-dismiss",
      "expansion-save-error",
      "expansion-history-error",
      "expansion-history-dismiss",
      "expansion-editor",
      "expansion-editor-text",
      "expansion-editor-save",
      "expansion-editor-cancel",
      "expansion-editor-error",
      "expansion-candidate-",
    ]
    #expect(ExpansionAccessibilityID.allFixed == expected)
  }

  @Test func candidateIdentifiersCarryTheCandidateID() {
    let id = UUID(uuidString: "11111111-2222-3333-4444-555555555555")
    #expect(id != nil)
    guard let id else { return }
    #expect(ExpansionAccessibilityID.candidate(id: id) == "expansion-candidate-\(id.uuidString)")
    #expect(
      ExpansionAccessibilityID.candidateSpeak(id: id)
        == "expansion-candidate-\(id.uuidString)-speak")
    #expect(
      ExpansionAccessibilityID.candidateEdit(id: id)
        == "expansion-candidate-\(id.uuidString)-edit")
    #expect(
      ExpansionAccessibilityID.candidateSave(id: id)
        == "expansion-candidate-\(id.uuidString)-save")
    #expect(
      ExpansionAccessibilityID.candidateText(id: id)
        == "expansion-candidate-\(id.uuidString)-text")
    #expect(
      ExpansionAccessibilityID.candidateAuthorship(id: id)
        == "expansion-candidate-\(id.uuidString)-authorship")
  }

  @Test func identifiersAreUniqueAndDisjointFromOtherScreens() {
    let id = UUID()
    let expansion =
      ExpansionAccessibilityID.allFixed
      + [
        ExpansionAccessibilityID.candidate(id: id),
        ExpansionAccessibilityID.candidateSpeak(id: id),
        ExpansionAccessibilityID.candidateEdit(id: id),
        ExpansionAccessibilityID.candidateSave(id: id),
        ExpansionAccessibilityID.candidateText(id: id),
        ExpansionAccessibilityID.candidateAuthorship(id: id),
      ]
    let shell = AppDestination.allCases.flatMap {
      [ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0)]
    }
    let output: [String] = [
      OutputCardAccessibilityID.card, OutputCardAccessibilityID.status,
      OutputCardAccessibilityID.text, OutputCardAccessibilityID.error,
      OutputCardAccessibilityID.stop, OutputCardAccessibilityID.replay,
    ]
    #expect(Set(expansion).count == expansion.count)
    #expect(Set(shell).isDisjoint(with: expansion))
    #expect(Set(output).isDisjoint(with: expansion))
    #expect(expansion.allSatisfy { $0.hasPrefix("expansion-") })
  }
}
