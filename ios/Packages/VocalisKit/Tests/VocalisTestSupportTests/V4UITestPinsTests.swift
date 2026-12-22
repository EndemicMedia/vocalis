import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// `VocalisUITests` links no package product, so `V4UITestSupport` pins the
/// expansion launch keys, scenario tokens, fixture values and accessibility
/// identifiers as literals. This suite reads that file and fails when one is
/// missing; `ExpansionAccessibilityIDTests` pins the package side of the
/// identifiers, so drift between the two copies breaks a test instead of
/// silently doing nothing in a UI test.
@Suite("V4 UI test support pins (V4-T12)")
struct V4UITestPinsTests {
  /// Every fixed identifier of the expansion screen (mirrors
  /// `ExpansionAccessibilityID.allFixed`).
  private static let fixedIdentifiers = [
    "expansion-screen", "expansion-input", "expansion-submit", "expansion-cancel",
    "expansion-retry", "expansion-regenerate", "expansion-fragment", "expansion-loading",
    "expansion-error", "expansion-partial", "expansion-empty-prompt", "expansion-empty-result",
    "expansion-candidates", "expansion-single-candidate", "expansion-speaking-status",
    "expansion-stop-speaking", "expansion-replay-speaking", "expansion-fallback",
    "expansion-fallback-speak", "expansion-save-feedback", "expansion-save-dismiss",
    "expansion-save-error", "expansion-history-error", "expansion-history-dismiss",
    "expansion-editor", "expansion-editor-text", "expansion-editor-save",
    "expansion-editor-cancel", "expansion-editor-error", "expansion-candidate-",
  ]

  private func uiTestSupportSource() throws -> String {
    let repositoryRoot = URL(filePath: #filePath)
      .deletingLastPathComponent()  // VocalisTestSupportTests
      .deletingLastPathComponent()  // Tests
      .deletingLastPathComponent()  // VocalisKit
      .deletingLastPathComponent()  // Packages
      .deletingLastPathComponent()  // ios
      .deletingLastPathComponent()  // repo root
    let supportURL = repositoryRoot.appending(path: "ios/VocalisUITests/V4UITestSupport.swift")
    return try String(contentsOf: supportURL, encoding: .utf8)
  }

  @Test func launchKeysAndScenarioTokensMatchUITestExpansionConfiguration() throws {
    let source = try uiTestSupportSource()
    #expect(source.contains("\"\(UITestExpansionConfiguration.scriptKey)\""))
    #expect(source.contains("\"\(UITestExpansionConfiguration.modelKey)\""))

    let steps: [UITestExpansionConfiguration.Step] = [
      .empty, .timeout, .unavailable, .malformed, .generationFailure, .hang,
    ]
    for step in steps {
      #expect(source.contains("\"\(step.token)\""), "missing scenario token \(step.token)")
    }
  }

  @Test func fragmentAndCandidatePinsMatchExpansionFixtures() throws {
    let source = try uiTestSupportSource()

    for id in ["en-everyday-water", "en-partial-mixed", "en-delayed-station"] {
      let fixture = try #require(ExpansionFixtures.fragment(id: id))
      #expect(source.contains("\"\(fixture.id)\""), "missing fragment id \(fixture.id)")
    }

    let happy = try #require(ExpansionFixtures.fragment(id: "en-everyday-water"))
    #expect(source.contains("\"\(happy.fragment)\""), "missing happy fragment text")
    for candidate in happy.candidates {
      #expect(source.contains("\"\(candidate.id)\""), "missing candidate id \(candidate.id)")
      #expect(source.contains("\"\(candidate.text)\""), "missing candidate text \(candidate.text)")
    }

    let partial = try #require(ExpansionFixtures.fragment(id: "en-partial-mixed"))
    #expect(source.contains("\"\(partial.fragment)\""), "missing partial fragment text")
    for candidate in partial.candidates {
      #expect(source.contains("\"\(candidate.id)\""), "missing candidate id \(candidate.id)")
      #expect(source.contains("\"\(candidate.text)\""), "missing candidate text \(candidate.text)")
    }
  }

  @Test func accessibilityIdentifiersAreAllPinned() throws {
    let source = try uiTestSupportSource()
    for identifier in Self.fixedIdentifiers {
      #expect(source.contains("\"\(identifier)\""), "missing identifier \(identifier)")
    }
  }
}
