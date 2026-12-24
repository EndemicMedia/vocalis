import UIKit
import VocalisContracts
import VocalisFeatures
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// The app wiring of Talk: the real idle timer, and the saved voice reaching
/// the speech that Talk and Urgent use.
@MainActor
final class TalkWiringHostedTests: XCTestCase {
  private let defaultsKey = UserDefaultsTTSVoicePreferencesStore.defaultKey

  override func tearDown() async throws {
    UIApplication.shared.isIdleTimerDisabled = false
    UserDefaults.standard.removeObject(forKey: defaultsKey)
  }

  func testTheScreenStaysOnWhileTalkListensAndIsReleasedWhenItPauses() throws {
    let session = AppSession(environment: TestComposition.makeEnvironment())
    let store = try XCTUnwrap(session.talkStore)
    XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)

    store.start()
    XCTAssertTrue(UIApplication.shared.isIdleTimerDisabled)

    store.enteredBackground()
    XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)

    store.send(.resume)
    XCTAssertTrue(UIApplication.shared.isIdleTimerDisabled)

    store.send(.pause)
    XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)
  }

  func testTheScreenSettingOfTheSystemIsRestoredAfterListening() throws {
    UIApplication.shared.isIdleTimerDisabled = true
    let session = AppSession(environment: TestComposition.makeEnvironment())
    let store = try XCTUnwrap(session.talkStore)
    store.start()
    store.send(.pause)
    XCTAssertTrue(UIApplication.shared.isIdleTimerDisabled)
  }

  func testTheSavedVoiceSettingsReachTheSpeechOfTalkAndUrgent() async throws {
    let saved = TTSVoicePreferences(
      voiceIdentifier: TTSFixtures.englishEnhanced.identifier, rate: 0.3, pitch: 1.2)
    await UserDefaultsTTSVoicePreferencesStore().save(saved)
    let environment = TestComposition.makeEnvironment()
    let session = AppSession(environment: environment)
    let base = try XCTUnwrap(environment.ttsService as? FakeTTSService)

    let speech = try XCTUnwrap(session.savedVoiceTTSService)
    try await speech.speak(TTSFixtures.englishUtterance)

    let spoken = await base.lastUtterance
    XCTAssertEqual(spoken?.voice, TTSFixtures.englishEnhanced)
    XCTAssertEqual(spoken?.rate, 0.3)
    XCTAssertEqual(spoken?.pitch, 1.2)
  }
}
