import XCTest

/// One way of looking at the app: light or dark, portrait or landscape, at the
/// default text size or one of the three largest Dynamic Type sizes.
struct ScreenLook: CustomStringConvertible {
  enum Size: String, CaseIterable {
    case standard = ""
    case largeXL = "-large-xl"
    case largeXXL = "-large-xxl"
    case largeXXXL = "-large-xxxl"

    /// The category the app is launched with, `nil` for the system default.
    var contentSizeCategory: String? {
      switch self {
      case .standard: nil
      case .largeXL: "UICTContentSizeCategoryAccessibilityXL"
      case .largeXXL: "UICTContentSizeCategoryAccessibilityXXL"
      case .largeXXXL: "UICTContentSizeCategoryAccessibilityXXXL"
      }
    }
  }

  var isDark: Bool
  var isLandscape: Bool
  var size: Size

  /// `<light|dark>-<portrait|landscape>[-large-<xl|xxl|xxxl>]`, the tail of a file name.
  var description: String {
    "\(isDark ? "dark" : "light")-\(isLandscape ? "landscape" : "portrait")\(size.rawValue)"
  }

  /// Every look the harness covers. `VOCALIS_SHOTS_LOOKS=standard` limits a
  /// run to the default text size and `large` to the three largest, for quick
  /// iterations; `ax5` is the default and the largest size only.
  @MainActor
  static var all: [ScreenLook] {
    let sizes: [Size]
    switch ProcessInfo.processInfo.environment["VOCALIS_SHOTS_LOOKS"] {
    case "standard": sizes = [.standard]
    case "large": sizes = Size.allCases.filter { $0 != .standard }
    case "ax5": sizes = [.standard, .largeXXXL]
    default: sizes = Size.allCases
    }
    return sizes.flatMap { size in
      [false, true].flatMap { dark in
        [false, true].map { ScreenLook(isDark: dark, isLandscape: $0, size: size) }
      }
    }
  }
}

/// Drives one launch of the app and saves a screenshot per state as an
/// attachment named `<state>-<look>`. `scripts/ci/capture-screens.sh` exports
/// them from the result bundle into `build/screens`.
@MainActor
final class ScreenSession {
  let app = XCUIApplication()
  let look: ScreenLook
  private let testCase: XCTestCase

  init(look: ScreenLook, testCase: XCTestCase, environment: [String: String]) {
    self.look = look
    self.testCase = testCase
    XCUIDevice.shared.appearance = look.isDark ? .dark : .light
    XCUIDevice.shared.orientation = look.isLandscape ? .landscapeLeft : .portrait
    app.launchArguments = ["--vocalis-test-mode"]
    if let category = look.size.contentSizeCategory {
      app.launchArguments += ["-UIPreferredContentSizeCategoryName", category]
    }
    app.launchEnvironment = environment.merging(Self.baseEnvironment) { given, _ in given }
    if look.isDark { app.launchEnvironment["VOCALIS_UITEST_APPEARANCE"] = "dark" }
    app.launch()
  }

  /// Deterministic data: no stored data, no speech delay beyond the long one.
  private static let baseEnvironment = [
    "VOCALIS_UITEST_TTS_SPEECH_MS": "30000"
  ]

  // MARK: Looking and waiting

  func element(_ identifier: String) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: identifier).firstMatch
  }

  /// The first element whose identifier matches the regular expression.
  func element(matching pattern: String, type: XCUIElement.ElementType = .button) -> XCUIElement {
    app.descendants(matching: type)
      .matching(NSPredicate(format: "identifier MATCHES %@", pattern)).firstMatch
  }

  /// Waits for the state; a state that never shows is a failure, not a gap.
  @discardableResult
  func waitFor(_ identifier: String, timeout: TimeInterval = 8) -> Bool {
    let found = element(identifier).waitForExistence(timeout: timeout)
    if !found { XCTFail("State \(identifier) never showed in \(look)") }
    return found
  }

  @discardableResult
  func waitFor(matching pattern: String, timeout: TimeInterval = 8) -> Bool {
    let found = element(matching: pattern).waitForExistence(timeout: timeout)
    if !found { XCTFail("No element matching \(pattern) showed in \(look)") }
    return found
  }

  // MARK: Acting

  func tap(_ identifier: String) {
    guard waitFor(identifier) else { return }
    settle(seconds: 0.4)
    scrollIntoView(element(identifier))
    element(identifier).tap()
  }

  /// Brings the element into view without touching it.
  func reveal(_ identifier: String) {
    guard waitFor(identifier) else { return }
    scrollIntoView(element(identifier))
  }

  /// For controls only some layouts have.
  func tapIfPresent(_ identifier: String) {
    if element(identifier).waitForExistence(timeout: 1) { tap(identifier) }
  }

  func tap(matching pattern: String) {
    guard waitFor(matching: pattern) else { return }
    let target = element(matching: pattern)
    scrollIntoView(target)
    target.tap()
  }

  func type(_ text: String, into identifier: String) {
    guard waitFor(identifier) else { return }
    element(identifier).tap()
    element(identifier).typeText(text)
  }

  /// Large text pushes buttons off screen; a few swipes bring them back.
  private func scrollIntoView(_ target: XCUIElement) {
    var swipes = 0
    while !isComfortablyOnScreen(target) && swipes < 6 {
      app.swipeUp()
      swipes += 1
    }
  }

  /// Hittable is not enough: a button cut off at the screen edge swallows taps,
  /// and so does one that scrolled under the pinned Stop voice button.
  private func isComfortablyOnScreen(_ target: XCUIElement) -> Bool {
    target.isHittable && target.frame.maxY < app.frame.maxY - 40 && !isUnderStop(target)
  }

  private func isUnderStop(_ target: XCUIElement) -> Bool {
    let stop = app.buttons["output-stop"]
    guard stop.exists, target.identifier != stop.identifier else { return false }
    return target.frame.intersects(stop.frame)
  }

  func scrollToTop() {
    // Not the app: in Face to face its middle is the half that never scrolls.
    for _ in 0..<4 { app.scrollViews.firstMatch.swipeDown() }
  }

  // MARK: Saving

  /// A fixed pause for transitions, which no element can announce.
  private func settle(seconds: TimeInterval = 0.8) {
    let pause = XCTestExpectation(description: "settle")
    pause.isInverted = true
    _ = XCTWaiter.wait(for: [pause], timeout: seconds)
  }

  /// Saves the screen as it is now, once its animations are done.
  func capture(_ state: String) {
    settle()
    let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    attachment.name = "\(state)-\(look)"
    attachment.lifetime = .keepAlways
    testCase.add(attachment)
  }

  /// Waits for `identifier`, then saves the screen under `state`.
  func capture(_ state: String, whenShowing identifier: String) {
    guard waitFor(identifier) else { return }
    capture(state)
  }
}

/// The base of the harness tests: failures never stop the other looks.
@MainActor
class ScreenshotHarnessTestCase: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = true
  }

  override func tearDownWithError() throws {
    MainActor.assumeIsolated {
      XCUIDevice.shared.orientation = .portrait
      XCUIDevice.shared.appearance = .light
    }
  }

  /// Runs `journey` once per look, with a fresh launch for each.
  func forEachLook(
    environment: [String: String] = [:], _ journey: (ScreenSession) -> Void
  ) {
    for look in ScreenLook.all {
      let session = ScreenSession(look: look, testCase: self, environment: environment)
      journey(session)
      session.app.terminate()
    }
  }
}
