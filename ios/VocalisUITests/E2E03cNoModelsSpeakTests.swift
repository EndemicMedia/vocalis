import XCTest

/// E2E-03c: the phrase bank speaks directly with no AI model artifacts
/// installed (V3-T12, FR-011, FR-056, FR-097).
///
/// In CI the app runs in test mode, where `TestComposition` wires only
/// deterministic fakes: no LLM, STT or TTS model is installed or loaded. The
/// hosted V3-T11 suite (`V3NoModelsAndOfflineTests`,
/// `testAppBundleAndCompositionsContainNoModelOrSTTArtifacts`) proves the app
/// bundle contains no model artifacts; this flow proves the UI needs none:
/// no model setup/download surface appears and a phrase still speaks.
///
/// Repeating this on a physical iPad with real model files uninstalled is
/// human gate H4.
final class E2E03cNoModelsSpeakTests: XCTestCase {
  /// Long enough that playback never finishes on its own during the flow.
  private let longSpeechMilliseconds = 30_000

  private let phraseText = "E2E no models phrase"

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testPhraseBankSpeaksWithNoModelArtifactsInstalled() {
    let app = V3UITestSupport.launch(
      store: "e2e03c-no-models", resetting: true, speechMilliseconds: longSpeechMilliseconds)
    LocalDataUITest.open(.phrases, in: app)
    V3UITestSupport.addPhrase(phraseText, in: app)

    // With no models installed the app must not prompt to set up or download
    // one before a direct phrase speak.
    let modelElements = app.descendants(matching: .any)
      .matching(NSPredicate(format: "identifier CONTAINS[c] %@", "model"))
    XCTAssertEqual(
      modelElements.count,
      0,
      "No model setup/download UI should appear when no model artifacts are installed"
    )

    // Direct phrase speak works without any AI model.
    LocalDataUITest.tap(V3UITestSupport.phraseSpeak(LocalDataUITest.firstPhraseID), in: app)
    V3UITestSupport.outputCard(in: app)
    V3UITestSupport.assertSpeaking(in: app)
    V3UITestSupport.assertSpokenText(phraseText, in: app)

    LocalDataUITest.tap(OutputCardUIIdentifier.stop, in: app)
    V3UITestSupport.assertPaused(in: app)
    V3UITestSupport.assertSpokenText(phraseText, in: app)
  }
}
