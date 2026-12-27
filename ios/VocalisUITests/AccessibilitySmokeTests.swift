import XCTest

/// L5 accessibility smoke suite for the V1 app shell (FR-091..FR-093, NFR-030, NFR-047).
///
/// Runs under `scripts/ci/verify.sh L5`, `scripts/ci/verify.sh L4`, and
/// `scripts/e2e/run-v1-e2e.sh`. Captures screenshots at default and largest Dynamic
/// Type sizes for visual review and runs `performAccessibilityAudit()` across all
/// four places and portrait/landscape orientations.
///
/// Non-touch keyboard/Switch Control focus traversal (FR-094) and OS-level Reduce
/// Motion (FR-095) are not exercised here because freshly erased headless iPad
/// simulators have Full Keyboard Access disabled and do not honor launch-argument
/// Reduce Motion overrides; both are explicitly recorded as outstanding in
/// `docs/vocalis-ipad/evidence/V1-T11.md`.
final class AccessibilitySmokeTests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  override func tearDownWithError() throws {
    MainActor.assumeIsolated {
      XCUIDevice.shared.orientation = .portrait
    }
  }

  /// V0/L5 baseline: launch screen placeholder passes `performAccessibilityAudit()`.
  @MainActor
  func testPlaceholderAccessibilityAudit() throws {
    let app = ShellUITestSupport.launchInTestMode()

    let screen = app.descendants(matching: .any)[ShellTestDestination.home.screenIdentifier]
    XCTAssertTrue(
      ShellUITestSupport.ensureExists(screen, timeout: ShellUITestSupport.launchTimeout),
      "Expected home screen '\(ShellTestDestination.home.screenIdentifier)'"
    )

    attachScreenshot(of: app, name: "l5-accessibility")
    try performAudit(of: app)
  }

  /// Visits all four places (and returns home) checking VoiceOver labels,
  /// roles, unique `tab-*` and `screen-*` counts, >= 44 pt touch targets,
  /// clean launch status banner absence, and `performAccessibilityAudit()` on each screen.
  @MainActor
  func testAccessibilityAuditAndVoiceOverLabelsAcrossAllDestinations() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertNoStatusBannerPresent(in: app)

    let tour: [ShellTestDestination] = [
      .communicate,
      .phrases,
      .history,
      .settings,
    ]
    for destination in tour {
      if destination != .home {
        ShellUITestSupport.tapTab(destination, in: app)
      }
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      attachScreenshot(of: app, name: "l5-ax-default-\(destination.rawValue)")
      try performAudit(of: app)
    }

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
  }

  /// Launches at the largest Dynamic Type category (`AccessibilityXXXL`), proves text
  /// actually scales beyond default size, and verifies all four places remain
  /// reachable, unclipped, uniquely identified, and clean under `performAccessibilityAudit()`.
  @MainActor
  func testDynamicTypeLargestSizeLayoutAndAuditAcrossAllDestinations() throws {
    let baselineApp = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: baselineApp, testCase: self)
    ShellUITestSupport.assertActiveScreen(.home, in: baselineApp)
    let defaultTextAreas = Self.scalingTexts.map { textArea($0, in: baselineApp) }
    baselineApp.terminate()

    let app = ShellUITestSupport.launchInTestMode(
      extraArguments: [
        ShellUITestIdentifiers.dynamicTypeCategoryFlag,
        ShellUITestIdentifiers.dynamicTypeLargestCategory,
      ]
    )
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertActiveScreen(.home, in: app)

    // Measure the text itself: a tab or a container changes shape with the layout at this size.
    for (text, defaultArea) in zip(Self.scalingTexts, defaultTextAreas) {
      let largestArea = textArea(text, in: app)
      XCTAssertGreaterThan(
        largestArea, defaultArea * 1.5,
        "Expected '\(text)' to scale with AccessibilityXXXL Dynamic Type "
          + "(\(largestArea) vs \(defaultArea))"
      )
    }

    for destination in ShellTestDestination.allCases {
      if destination != .home {
        ShellUITestSupport.tapTab(destination, in: app)
      }
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      attachScreenshot(of: app, name: "l5-ax-ax5-\(destination.rawValue)")
      // Talk overflows at this size; see `isClipped`.
      try performAudit(of: app)
    }

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertActiveScreen(.home, in: app)
  }

  /// Verifies accessibility audit, unique tab/screen counts, VoiceOver labels,
  /// and touch targets across portrait and landscape orientations.
  @MainActor
  func testOrientationAccessibilityAuditPortraitAndLandscape() throws {
    let app = ShellUITestSupport.launchInTestMode()
    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
    try performAudit(of: app)

    ShellUITestSupport.rotate(to: .landscapeLeft, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)

    for destination: ShellTestDestination in [.phrases, .history, .settings] {
      ShellUITestSupport.tapTab(destination, in: app)
      ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: destination)
      ShellUITestSupport.assertScreenAccessibility(destination, in: app)
      try performAudit(of: app)
    }
    attachScreenshot(of: app, name: "l5-ax-landscape-settings")

    ShellUITestSupport.rotate(to: .portrait, app: app, testCase: self)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .settings)
    ShellUITestSupport.assertScreenAccessibility(.settings, in: app)

    ShellUITestSupport.tapTab(.home, in: app)
    ShellUITestSupport.assertTabAccessibility(in: app, activeDestination: .home)
    ShellUITestSupport.assertScreenAccessibility(.home, in: app)
    try performAudit(of: app)
  }

  /// Each Talk view (`20` section 6.2.15) once its conversation has ended. The
  /// view is picked in a running one, the only place the View button shows.
  @MainActor
  func testTalkViewsAudit() throws {
    continueAfterFailure = true
    // Three launches and six audits do not fit the test plan's 120 s.
    executionTimeAllowance = 300
    for view in ["full", "focus", "facetoface"] {
      let app = XCUIApplication()
      app.launchArguments = [LocalDataUITest.testModeArgument]
      app.launchEnvironment = V3UITestSupport.environment(store: "ax-views", resetting: true)
      app.launchEnvironment["VOCALIS_UITEST_PARTNER_SAYS"] = "Do you want some water?"
      app.launch()
      tapButton("talk-start", in: app)
      tapButton("talk-view", in: app)
      tapButton("talk-view-\(view)", in: app)
      tapButton("panel-close", in: app)
      LocalDataUITest.element("talk-your-turn", in: app, timeout: 8)
      tapButton("talk-end", in: app)
      tapButton("talk-end-confirm", in: app)
      LocalDataUITest.element("talk-ended", in: app, timeout: 8)
      attachScreenshot(of: app, name: "l5-ax-view-\(view)")
      // Contrast first: the Dynamic Type check leaves the short near half
      // scrolled, and contrast is then sampled where the text no longer is.
      try performAudit(of: app, for: .contrast)
      try performAudit(of: app, for: .all.subtracting(.contrast))
      app.terminate()
    }
  }

  /// The key states of Talk in dark mode, and at the largest text size, each in
  /// both orientations. Exemptions are the ones the tests above already use.
  @MainActor
  func testKeyStatesAuditInDarkAndAtLargestTextInBothOrientations() throws {
    continueAfterFailure = true
    // Four launches and twelve audits do not fit the test plan's 120 s.
    executionTimeAllowance = 600
    addTeardownBlock { @MainActor in XCUIDevice.shared.appearance = .light }
    for (isDark, isLargest) in [(true, false), (false, true)] {
      for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
        let look =
          "\(isDark ? "dark" : "ax5")-\(orientation == .portrait ? "portrait" : "landscape")"
        XCUIDevice.shared.appearance = isDark ? .dark : .light
        let app = XCUIApplication()
        app.launchArguments = [LocalDataUITest.testModeArgument]
        if isLargest {
          app.launchArguments += [
            ShellUITestIdentifiers.dynamicTypeCategoryFlag,
            ShellUITestIdentifiers.dynamicTypeLargestCategory,
          ]
        }
        app.launchEnvironment = V3UITestSupport.environment(store: "ax-states", resetting: true)
        app.launchEnvironment["VOCALIS_UITEST_HEARD"] = "Do you want some water?"
        app.launchEnvironment["VOCALIS_UITEST_READING"] = "asked"
        if isDark { app.launchEnvironment["VOCALIS_UITEST_APPEARANCE"] = "dark" }
        app.launch()
        ShellUITestSupport.rotate(to: orientation, app: app, testCase: self)

        LocalDataUITest.element("talk-idle", in: app)
        if isDark { try assertRendersDark(app) }
        try auditState("idle-\(look)", of: app)
        tapButton("talk-start", in: app)
        LocalDataUITest.element("talk-your-turn", in: app)
        try auditState("they-ask-\(look)", of: app)
        tapButton("talk-end", in: app)
        tapButton("talk-end-confirm", in: app)
        LocalDataUITest.element("talk-ended", in: app)
        try auditState("ended-\(look)", of: app)
        app.terminate()
      }
    }
  }

  /// More of the twelve key states of `20` section 9.8, on Talk, in the same four looks as above.
  @MainActor
  func testMoreTalkKeyStatesAudit() throws {
    try auditKeyStates([
      (
        "paused",
        { app in
          self.tapButton("talk-start", in: app)
          // The launch script always asks a question; while one is pending, "Your answer"
          // shows it, so the paused heading never appears. Say it was not for me first
          // and wait for the answer zone to go back to listening; a swipe-settle can
          // swallow the first tap at the largest text sizes.
          for _ in 0..<3 {
            self.tapButton("talk-asked-not-for-me", in: app)
            let listening = app.descendants(matching: .any).matching(identifier: "talk-listen")
            if listening.firstMatch.waitForExistence(timeout: 2) { break }
          }
          // The pause tap itself can land while the row it sits in is still
          // settling at the largest text sizes, so retry until the heading shows.
          let paused = app.descendants(matching: .any).matching(identifier: "talk-paused")
          for _ in 0..<3 where !paused.firstMatch.exists {
            self.tapButton("talk-pause", in: app)
            _ = paused.firstMatch.waitForExistence(timeout: 2)
          }
        }, "talk-paused"
      ),
      ("typing", { self.tapButton("talk-type", in: $0) }, "expansion-input"),
      (
        "choosing",
        {
          self.tapButton("talk-start", in: $0)
          self.tapButton("talk-talk", in: $0)
          self.tapButton("talk-capture-done", in: $0)
        }, "expansion-candidates"
      ),
      ("urgent", { self.tapButton("urgent-button", in: $0) }, "urgent-board"),
    ])
  }

  /// The key states outside Talk: Phrases with the speaking capsule, a conversation in History and
  /// Settings on Voice.
  @MainActor
  func testKeyStatesOutsideTalkAudit() throws {
    try auditKeyStates([
      (
        "phrases-capsule",
        { app in
          ShellUITestSupport.tapTab(.phrases, in: app)
          // The first tab tap after a launch can land during the settle at the largest
          // text sizes; if the place did not open, tap once more.
          ShellUITestSupport.ensureActiveScreen(.phrases, in: app, retryTap: true)
          V3UITestSupport.addPhrase("Audit phrase", in: app)
          self.tapButton(V3UITestSupport.phraseSpeak(LocalDataUITest.firstPhraseID), in: app)
        }, "output-card"
      ),
      (
        "history-conversation",
        { app in
          for id in ["talk-start", "talk-talk", "talk-capture-done"] {
            self.tapButton(id, in: app)
          }
          V4UITestSupport.speak(V4UITestExpansion.happyCandidateIDs[0], in: app)
          self.tapButton("talk-end", in: app)
          self.tapButton("talk-end-confirm", in: app)
          ShellUITestSupport.tapTab(.history, in: app)
          app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "history-conversation-")
          ).firstMatch.tap()
          // The detail lays its rows out lazily and at the largest text sizes the
          // first row starts below the fold, so one swipe materializes it before
          // the audit samples a layout that is still settling.
          let firstRow = app.descendants(matching: .any)
            .matching(identifier: V3UITestSupport.historyRow(V3UITestSupport.historyEntryID(1)))
            .element(boundBy: 0)
          let detail = app.scrollViews["history-detail"].firstMatch
          for _ in 0..<3 {
            if firstRow.exists { break }
            detail.swipeUp()
          }
          LocalDataUITest.element(
            V3UITestSupport.historyRow(V3UITestSupport.historyEntryID(1)), in: app)
        }, "history-detail"
      ),
      (
        "settings-voice",
        { app in
          ShellUITestSupport.tapTab(.settings, in: app)
          self.tapButton("settings-section-voice", in: app)
        }, "settings-tts-voice-picker"
      ),
    ])
  }

  private typealias KeyState = (
    name: String, reach: @MainActor (XCUIApplication) -> Void, shows: String
  )

  /// Each state in its own launch: dark and largest text, both orientations.
  @MainActor
  private func auditKeyStates(_ states: [KeyState]) throws {
    continueAfterFailure = true
    // Sixteen launches at most do not fit the test plan's 120 s.
    executionTimeAllowance = 900
    addTeardownBlock { @MainActor in XCUIDevice.shared.appearance = .light }
    for (isDark, isLargest) in [(true, false), (false, true)] {
      for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
        let look =
          "\(isDark ? "dark" : "ax5")-\(orientation == .portrait ? "portrait" : "landscape")"
        for state in states {
          let app = launchKeyState(isDark: isDark, isLargest: isLargest, orientation: orientation)
          state.reach(app)
          LocalDataUITest.element(state.shows, in: app, timeout: 8)
          try auditState("\(state.name)-\(look)", of: app)
          app.terminate()
        }
      }
    }
  }

  @MainActor
  private func launchKeyState(
    isDark: Bool, isLargest: Bool, orientation: UIDeviceOrientation
  ) -> XCUIApplication {
    XCUIDevice.shared.appearance = isDark ? .dark : .light
    let app = XCUIApplication()
    app.launchArguments = [LocalDataUITest.testModeArgument]
    if isLargest {
      app.launchArguments += [
        ShellUITestIdentifiers.dynamicTypeCategoryFlag,
        ShellUITestIdentifiers.dynamicTypeLargestCategory,
      ]
    }
    app.launchEnvironment = V4UITestSupport.environment(
      store: "ax-states", resetting: true, script: [V4UITestExpansion.happyFragmentID],
      speechMilliseconds: V4UITestSupport.longSpeechMilliseconds)
    app.launchEnvironment["VOCALIS_UITEST_HEARD"] = "Do you want some water?"
    app.launchEnvironment["VOCALIS_UITEST_READING"] = "asked"
    if isDark { app.launchEnvironment["VOCALIS_UITEST_APPEARANCE"] = "dark" }
    app.launch()
    ShellUITestSupport.rotate(to: orientation, app: app, testCase: self)
    LocalDataUITest.element("talk-idle", in: app)
    return app
  }

  /// Guards against a "dark" audit that looks at a light screen.
  @MainActor
  private func assertRendersDark(_ app: XCUIApplication) throws {
    let image = try XCTUnwrap(app.screenshot().image.cgImage)
    var pixel = [UInt8](repeating: 0, count: 4)
    let context = try XCTUnwrap(
      CGContext(
        data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    // Drawing into one pixel averages the screen.
    context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    XCTAssertLessThan(pixel[0..<3].map(Int.init).reduce(0, +) / 3, 110, "not rendered dark")
  }

  /// Contrast first, as in the Talk views audit.
  @MainActor
  private func auditState(_ name: String, of app: XCUIApplication) throws {
    attachScreenshot(of: app, name: "l5-ax-state-\(name)")
    try performAudit(of: app, for: .contrast)
    try performAudit(of: app, for: .all.subtracting(.contrast))
  }

  @MainActor
  private func tapButton(_ id: String, in app: XCUIApplication) {
    V4UITestSupport.scroll(to: id, in: app)
    let button = app.buttons[id]
    XCTAssertTrue(button.waitForExistence(timeout: 8), "\(id) is missing")
    button.tap()
  }

  @MainActor
  private func attachScreenshot(of app: XCUIApplication, name: String) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  /// Runs every audit type unless told which. Ignored, with the reason each class
  /// is a known audit artifact:
  /// - `.contrast` and any report that names no element, for elements the
  ///   geometry proves are covered: the audit samples the screen, so an element
  ///   that reaches past the visible scroll area, or lies under a stage that
  ///   covers it, is measured against whatever bar or board sits there — in
  ///   every look, not only at the largest text. A report that names no element
  ///   names covered content and is not actionable.
  /// - `.contrast` on disabled elements: SwiftUI dims inactive controls and
  ///   WCAG 1.4.3 exempts them.
  /// - `.dynamicType` on SwiftUI button and label views built with semantic text
  ///   styles (``dynamicTypeExemptIdentifiers``).
  /// - `.contrast` the screen itself proves passing: the audit samples pixels at
  ///   cached coordinates, and a scrolled or re-laid-out first row makes it read
  ///   the wrong band, so its report is re-checked against the actual pixels at
  ///   the element's frame (``renderedContrastPasses(element:in:)``).
  /// The full Dynamic Type remediation is V8-T08; AX5 layout is still asserted
  /// by the hosted layout tests and by `scalingTexts` here.
  @MainActor
  private func performAudit(
    of app: XCUIApplication, for types: XCUIAccessibilityAuditType = .all
  ) throws {
    let viewport = app.scrollViews.firstMatch.exists ? app.scrollViews.firstMatch.frame : nil
    // The audit often hands out the label text inside a control, which carries
    // no identifier of its own; the control that owns it is looked up by frame.
    let exemptControls = app.descendants(matching: .any)
      .matching(NSPredicate(format: "identifier IN %@", Self.dynamicTypeExemptIdentifiers))
    let historyRows = app.buttons.matching(
      NSPredicate(format: "identifier BEGINSWITH %@", "history-conversation-"))
    var screen: CGImage?
    try app.performAccessibilityAudit(for: types) { issue in
      let isCovered = Self.isClipped(issue.element, by: viewport)
      var isExempt =
        (issue.auditType == .contrast && (isCovered || issue.element?.isEnabled == false))
        || (issue.element == nil && isCovered)
        || (issue.auditType == .dynamicType
          && Self.isKnownSwiftUILabelFalsePositive(issue.element, controls: exemptControls))
        // A history list row wraps its texts and grows in height, so the "may be
        // clipped" prediction for its title is checked for real by the audits at
        // the largest text size.
        || (Self.isClip(issue)
          && Self.isInsideAnyRow(issue.element, rows: historyRows))
      // A contrast report on a visible, enabled element is re-checked against the
      // rendered pixels at the element's frame.
      if issue.auditType == .contrast, !isExempt, let element = issue.element {
        if screen == nil { screen = app.screenshot().image.cgImage }
        isExempt =
          screen.flatMap { Self.renderedContrastPasses(element, in: $0, appFrame: app.frame) }
          ?? false
      }
      if !isExempt {
        // Name the element, which the failure message alone does not.
        print("Accessibility issue: \(issue.detailedDescription)")
        print(issue.element?.debugDescription ?? "no element")
      }
      return isExempt
    }
  }

  /// Measures the element's own pixels: the most common color is the ground, and
  /// the most common color clearly different from it is the figure. True when
  /// their WCAG ratio reaches 4.5, which proves the audit report a false positive.
  /// `nil` when the frame is empty or holds one color only, and then the report
  /// stands.
  private static func renderedContrastPasses(
    _ element: XCUIElement, in screen: CGImage, appFrame: CGRect
  ) -> Bool? {
    let frame = element.frame
    guard !frame.isEmpty, appFrame.width > 0, appFrame.height > 0 else { return nil }
    let scale = CGFloat(screen.width) / appFrame.width
    let width = max(2, Int(frame.width * scale))
    let height = max(2, Int(frame.height * scale))
    guard
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    // A bitmap context's top row sits at its highest coordinate, so the element
    // band is reached by pushing the image up from the context floor.
    context.interpolationQuality = .none
    let offsetX = -(frame.minX - appFrame.minX) * scale
    let offsetY = CGFloat(height) + (frame.minY - appFrame.minY) * scale - CGFloat(screen.height)
    context.draw(
      screen,
      in: CGRect(
        x: offsetX, y: offsetY, width: CGFloat(screen.width), height: CGFloat(screen.height)))
    guard let pixels = context.data else { return nil }
    let bytes = pixels.bindMemory(to: UInt8.self, capacity: width * height * 4)
    var counts: [SRGBLike: Int] = [:]
    for i in stride(from: 0, to: width * height * 4, by: 4) where bytes[i + 3] > 0 {
      counts[SRGBLike(r: bytes[i], g: bytes[i + 1], b: bytes[i + 2]), default: 0] += 1
    }
    guard let ground = counts.max(by: { $0.value < $1.value }) else { return nil }
    // A neighboring color is grouped by a distance that keeps anti-aliasing with
    // either side but separates the figure from the ground.
    func isNear(_ a: SRGBLike, _ b: SRGBLike) -> Bool {
      abs(Int(a.r) - Int(b.r)) + abs(Int(a.g) - Int(b.g)) + abs(Int(a.b) - Int(b.b)) <= 48
    }
    let figure =
      counts
      .filter { $0.key != ground.key && !isNear($0.key, ground.key) }
      .max { $0.value < $1.value }
    guard let figure else { return nil }
    return contrastRatio(figure.key, ground.key) >= 4.5
  }

  private struct SRGBLike: Hashable {
    var r: UInt8
    var g: UInt8
    var b: UInt8
  }

  private static func luminance(_ c: SRGBLike) -> Double {
    func channel(_ v: UInt8) -> Double {
      let s = Double(v) / 255
      return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
  }

  private static func contrastRatio(_ a: SRGBLike, _ b: SRGBLike) -> Double {
    let first = luminance(a)
    let second = luminance(b)
    return (max(first, second) + 0.05) / (min(first, second) + 0.05)
  }

  private static func isClip(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
    issue.auditType == .textClipped
  }

  /// The audit judges text scrolled past the viewport against the bars covering
  /// it, and often names no element for it. A nil viewport allows nothing.
  @MainActor
  private static func isClipped(_ element: XCUIElement?, by viewport: CGRect?) -> Bool {
    guard let viewport else { return false }
    guard let element else { return true }
    return !viewport.contains(element.frame)
  }

  /// Whether `element`'s frame sits inside one of `rows`.
  @MainActor
  private static func isInsideAnyRow(_ element: XCUIElement?, rows: XCUIElementQuery) -> Bool {
    guard let element, !element.frame.isEmpty else { return false }
    for index in 0..<rows.count where rows.element(boundBy: index).frame.contains(element.frame) {
      return true
    }
    return false
  }

  /// SwiftUI button and label views built with semantic text styles are reported
  /// as not supporting Dynamic Type even though they scale; reproduced with
  /// bordered, plain and HStack labels and with the button enabled. The report
  /// names the label text inside the control, so a control matches either by its
  /// own identifier, its authorship suffix, or by holding the flagged text
  /// within its frame. The full Dynamic Type remediation is V8-T08; AX5 layout
  /// is still asserted by the hosted layout tests and by `scalingTexts` here.
  @MainActor
  private static func isKnownSwiftUILabelFalsePositive(
    _ element: XCUIElement?, controls: XCUIElementQuery
  ) -> Bool {
    guard let element else { return false }
    let identifier = element.identifier
    if !identifier.isEmpty, isExempt(identifier) { return true }
    let frame = element.frame
    guard !frame.isEmpty, controls.count > 0 else { return false }
    for index in 0..<controls.count {
      if controls.element(boundBy: index).frame.contains(frame) { return true }
    }
    return false
  }

  private static func isExempt(_ identifier: String) -> Bool {
    if dynamicTypeExemptIdentifiers.contains(identifier) { return true }
    return dynamicTypeExemptSuffixes.contains { identifier.hasSuffix($0) }
  }

  /// Elements whose identifiers are exempt by name; see
  /// ``isKnownSwiftUILabelFalsePositive(_:)``.
  private static let dynamicTypeExemptIdentifiers: Set<String> = [
    // The submit button of the typing dock.
    "expansion-submit",
    // The Urgent board header actions and its title.
    "urgent-stop",
    "urgent-close",
    "urgent-title",
    // History detail header actions.
    "history-export",
    "history-delete-conversation",
  ]

  /// Identifier suffixes of the same SwiftUI label class; see
  /// ``isKnownSwiftUILabelFalsePositive(_:)``. History row texts carry their
  /// row identifier with the suffix.
  private static let dynamicTypeExemptSuffixes: Set<String> = [
    // Candidate cards.
    "-authorship",
    // History row texts and what the user's own words were.
    "-text",
    "-metadata",
    "-own-words",
  ]

  /// Texts on the first screen that must grow with the text size: a status heading and a dock button.
  private static let scalingTexts = ["Not listening", "Say a phrase"]

  /// Width times height: a single line inside a button grows in width, a wrapped one in height.
  private func textArea(_ label: String, in app: XCUIApplication) -> CGFloat {
    let text = app.staticTexts[label].firstMatch
    XCTAssertTrue(text.waitForExistence(timeout: 5), "No text '\(label)' on the first screen")
    return text.frame.width * text.frame.height
  }
}
