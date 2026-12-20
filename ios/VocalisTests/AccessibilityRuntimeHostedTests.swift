import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted simulator tests covering V1-T11 in-process layout and rendering checks without
/// modifying app source:
/// - V1-T08 `StatusBannerIdentifier` and interim `ShellStatusBar` identifier stability and
///   collision checks.
/// - Rendered `StatusBannerHost` pixel updates across all four severities, message
///   replacement, Retry presence/action, and Dismiss collapse.
/// - Largest Dynamic Type (`accessibilityExtraExtraExtraLarge`) layout fits for
///   `StatusBannerHost` (regular and compact `375x600`), interim `ShellStatusBar`, and
///   V1-T06/V1-T07 `ShellNavigationView` + `DestinationRootView`.
///
/// Note: SwiftUI `_UIHostingView.accessibilityElements` is empty in `VocalisTests` without
/// XCUITest's AX daemon, so live rendered VoiceOver label (`status-banner-message`) and
/// hittable button assertions in XCUITest remain blocked until A0 mounts `StatusBannerHost`
/// with a test-mode launch fixture in `ContentView.swift` (tracked in V1-T11 evidence).
@MainActor
final class AccessibilityRuntimeHostedTests: XCTestCase {
  private var window: UIWindow?
  private var animationsWereEnabled = true

  override func setUp() async throws {
    try await super.setUp()
    animationsWereEnabled = UIView.areAnimationsEnabled
    UIView.setAnimationsEnabled(false)
  }

  override func tearDown() async throws {
    closeWindow()
    UIView.setAnimationsEnabled(animationsWereEnabled)
    try await super.tearDown()
  }

  /// Verifies V1-T08 `StatusBannerIdentifier` and interim `ShellStatusBar` identifiers
  /// match documented constants and never collide with shell tab/screen/placeholder IDs.
  func testStatusBannerIdentifiersAreDistinctAndMatchContracts() {
    XCTAssertEqual(StatusBannerIdentifier.banner, "status-banner")
    XCTAssertEqual(StatusBannerIdentifier.message, "status-banner-message")
    XCTAssertEqual(StatusBannerIdentifier.dismiss, "status-banner-dismiss")
    XCTAssertEqual(StatusBannerIdentifier.retry, "status-banner-retry")

    XCTAssertEqual(ShellAccessibilityIdentifiers.statusBanner, "shell-status-banner")
    XCTAssertEqual(ShellAccessibilityIdentifiers.statusDismiss, "shell-status-dismiss")
    XCTAssertEqual(ShellAccessibilityIdentifiers.statusRetry, "shell-status-retry")
    XCTAssertEqual(
      ShellAccessibilityIdentifiers.statusBanner,
      Vocalis.ShellAccessibilityID.statusBanner
    )
    XCTAssertEqual(
      ShellAccessibilityIdentifiers.statusDismiss,
      Vocalis.ShellAccessibilityID.statusDismiss
    )
    XCTAssertEqual(
      ShellAccessibilityIdentifiers.statusRetry,
      Vocalis.ShellAccessibilityID.statusRetry
    )

    let featureBannerIDs = [
      StatusBannerIdentifier.banner,
      StatusBannerIdentifier.message,
      StatusBannerIdentifier.dismiss,
      StatusBannerIdentifier.retry,
    ]
    XCTAssertEqual(Set(featureBannerIDs).count, featureBannerIDs.count)

    let designSystemShellIDs =
      AppDestination.allCases.map { VocalisDesignSystem.ShellAccessibilityID.tab($0) }
      + AppDestination.allCases.map { VocalisDesignSystem.ShellAccessibilityID.screen($0) }
      + AppDestination.allCases.map { VocalisDesignSystem.ShellAccessibilityID.placeholderBody($0) }
      + [VocalisDesignSystem.ShellAccessibilityID.placeholderComingSoon]

    let combined = featureBannerIDs + designSystemShellIDs + ShellAccessibilityIdentifiers.all
    let uniqueFeatureAndShell =
      Set(featureBannerIDs).intersection(Set(designSystemShellIDs)).isEmpty
    XCTAssertTrue(
      uniqueFeatureAndShell,
      "StatusBannerIdentifier values must not collide with ShellAccessibilityID values"
    )
    XCTAssertGreaterThan(Set(combined).count, featureBannerIDs.count)
  }

  /// Mounts V1-T08 `StatusBannerHost` with `AppStatusPresenter` in a hosted iPad window,
  /// presents all four severities, and verifies the rendered view updates distinct pixels
  /// on each replacement, renders Retry when offered, and collapses on Retry/Dismiss.
  func testStatusBannerHostRendersAllSeveritiesAndUpdatesOnReplacement() throws {
    let presenter = AppStatusPresenter()
    let host = try present(
      VStack(spacing: 0) {
        StatusBannerHost(presenter: presenter)
        Spacer(minLength: 0)
      }
      .vocalisBackground(.background),
      size: CGSize(width: 834, height: 320),
      sizeClass: .regular,
      contentSizeCategory: .large,
      style: .light
    )

    let emptySnapshot = try XCTUnwrap(renderPNG(of: host))
    var severitySnapshots: [Data] = []

    for fixture in ShellFixtures.allMessages {
      presenter.present(fixture, retry: nil)
      settle()

      let snapshot = try XCTUnwrap(renderPNG(of: host))
      XCTAssertNotEqual(
        snapshot,
        emptySnapshot,
        "Expected rendered StatusBannerHost to draw content for \(fixture.severity.rawValue)"
      )
      for prior in severitySnapshots {
        XCTAssertNotEqual(
          snapshot,
          prior,
          "Expected rendered pixels to change when replacing with \(fixture.severity.rawValue)"
        )
      }
      severitySnapshots.append(snapshot)
    }

    // Presenting with a retry action must render differently than the same message without retry.
    presenter.present(ShellFixtures.errorMessage, retry: nil)
    settle()
    let withoutRetrySnapshot = try XCTUnwrap(renderPNG(of: host))

    var retryCount = 0
    presenter.present(ShellFixtures.errorMessage) {
      retryCount += 1
    }
    settle()
    let withRetrySnapshot = try XCTUnwrap(renderPNG(of: host))
    XCTAssertNotEqual(
      withRetrySnapshot,
      withoutRetrySnapshot,
      "Expected StatusBannerHost to render Retry button when retry action is provided"
    )

    presenter.retry()
    settle(duration: 0.45)
    XCTAssertEqual(retryCount, 1)
    XCTAssertEqual(try XCTUnwrap(renderPNG(of: host)), emptySnapshot)

    presenter.present(ShellFixtures.warningMessage, retry: nil)
    settle()
    XCTAssertNotEqual(try XCTUnwrap(renderPNG(of: host)), emptySnapshot)
    presenter.dismiss()
    settle(duration: 0.45)
    XCTAssertEqual(try XCTUnwrap(renderPNG(of: host)), emptySnapshot)
  }

  /// Renders V1-T08 `StatusBannerHost` at largest Dynamic Type (`AccessibilityXXXL`)
  /// in a regular dark iPad window (`834x1210`), verifying the banner fits inside window
  /// bounds without clipping Retry/Dismiss actions and collapses cleanly on dismiss.
  func testStatusBannerHostRegularAX5FitsWithinWindow() throws {
    let presenter = AppStatusPresenter()
    let windowSize = CGSize(width: 834, height: 1210)
    let bannerHost = try present(
      StatusBannerHost(presenter: presenter)
        .vocalisPadding()
        .vocalisBackground(.background),
      size: windowSize,
      sizeClass: .regular,
      contentSizeCategory: .accessibilityExtraExtraExtraLarge,
      style: .dark
    )

    let proposal = CGSize(width: windowSize.width, height: CGFloat.greatestFiniteMagnitude)
    let emptySize = bannerHost.sizeThatFits(in: proposal)

    presenter.present(ShellFixtures.errorMessage, retry: {})
    settle()

    let shownSize = bannerHost.sizeThatFits(in: proposal)
    attachScreenshot(of: bannerHost, name: "hosted-status-banner-ax5-dark-regular")
    XCTAssertGreaterThanOrEqual(shownSize.height, emptySize.height + 88)
    XCTAssertLessThanOrEqual(
      shownSize.height,
      windowSize.height,
      "Regular AX5 StatusBannerHost height (\(shownSize.height)) must fit within window height (\(windowSize.height))"
    )
    XCTAssertLessThanOrEqual(
      shownSize.width,
      windowSize.width + 1,
      "Regular AX5 StatusBannerHost width (\(shownSize.width)) must fit within window width (\(windowSize.width))"
    )

    presenter.dismiss()
    settle()
    XCTAssertEqual(bannerHost.sizeThatFits(in: proposal).height, emptySize.height, accuracy: 0.5)
  }

  /// Renders V1-T08 `StatusBannerHost` at largest Dynamic Type (`AccessibilityXXXL`)
  /// in a compact Stage Manager minimum window (`375x600`), verifying `ViewThatFits`
  /// adapts to the offered window height (stacking Retry and Dismiss vertically below
  /// a scrollable message area) so the banner fits within `375x600` without clipping
  /// or truncating actions.
  func testStatusBannerHostCompactAX5FitsWithinWindow() throws {
    let presenter = AppStatusPresenter()
    let windowSize = CGSize(width: 375, height: 600)
    let bannerHost = try present(
      StatusBannerHost(presenter: presenter)
        .vocalisPadding()
        .vocalisBackground(.background),
      size: windowSize,
      sizeClass: .compact,
      contentSizeCategory: .accessibilityExtraExtraExtraLarge,
      style: .light
    )

    presenter.present(ShellFixtures.errorMessage, retry: {})
    settle()

    let offeredCompact = bannerHost.sizeThatFits(in: windowSize)
    let offeredShort = bannerHost.sizeThatFits(in: CGSize(width: windowSize.width, height: 400))
    let measurementNote = String(
      format: "Compact AX5 StatusBannerHost: offered375x600=%.1fx%.1f offered375x400=%.1fx%.1f",
      offeredCompact.width,
      offeredCompact.height,
      offeredShort.width,
      offeredShort.height
    )
    let noteAttachment = XCTAttachment(string: measurementNote)
    noteAttachment.name = "hosted-status-banner-ax5-compact-measurements"
    noteAttachment.lifetime = .keepAlways
    add(noteAttachment)

    attachScreenshot(of: bannerHost, name: "hosted-status-banner-ax5-light-compact-stage-min")
    XCTAssertGreaterThanOrEqual(offeredCompact.height, 88)
    XCTAssertLessThanOrEqual(
      offeredCompact.height,
      windowSize.height,
      "Compact AX5 StatusBannerHost fitted height (\(offeredCompact.height) pt) must fit within "
        + "Stage Manager minimum window height (\(windowSize.height) pt)"
    )
    XCTAssertLessThanOrEqual(
      offeredCompact.width,
      windowSize.width + 1,
      "Compact AX5 StatusBannerHost width (\(offeredCompact.width)) must fit within window width (\(windowSize.width))"
    )
    XCTAssertLessThanOrEqual(
      offeredShort.height,
      400,
      "Compact AX5 StatusBannerHost must also adapt to shorter 400 pt offered height (got \(offeredShort.height))"
    )

    presenter.dismiss()
    settle(duration: 0.45)
    let dismissedSize = bannerHost.sizeThatFits(in: windowSize)
    XCTAssertLessThan(dismissedSize.height, offeredCompact.height)
  }

  /// Renders the currently wired `VocalisShellView` + `ShellStatusBar` at largest Dynamic Type
  /// (`AccessibilityXXXL`), verifying the status banner pushes shell content down without
  /// overlapping and restores top alignment immediately upon retry.
  func testInterimShellStatusBarRendersAtLargestDynamicTypeAndDismisses() throws {
    let shell = AppShellModel()
    let view = VocalisShellView(
      shell: shell,
      destination: { destination in
        ShellPlaceholderScreen(destination: destination, isTestMode: true)
      },
      statusBanner: { presenter in
        ShellStatusBar(presenter: presenter)
      }
    )
    let host = try present(
      view,
      size: CGSize(width: 834, height: 1210),
      sizeClass: .regular,
      contentSizeCategory: .accessibilityExtraExtraExtraLarge,
      style: .light
    )

    let split = try XCTUnwrap(find(UISplitViewController.self, in: host))
    XCTAssertEqual(split.view.convert(split.view.bounds, to: nil).minY, 0, accuracy: 1)

    var retried = 0
    shell.statusPresenter.present(ShellFixtures.errorMessage) {
      retried += 1
    }
    settle()

    let shiftedTop = split.view.convert(split.view.bounds, to: nil).minY
    XCTAssertGreaterThanOrEqual(shiftedTop, 44)
    XCTAssertLessThan(shiftedTop, 600)
    attachScreenshot(of: host, name: "hosted-interim-status-bar-ax5")

    shell.statusPresenter.retry()
    settle()
    XCTAssertEqual(retried, 1)
    XCTAssertEqual(split.view.convert(split.view.bounds, to: nil).minY, 0, accuracy: 1)
  }

  /// Renders V1-T06/V1-T07 `ShellNavigationView` + `DestinationRootView` at largest
  /// Dynamic Type (`AccessibilityXXXL`) in both regular (sidebar) and narrow compact
  /// (`375x600`, `ShellBottomBar` 2-column grid) windows, verifying every destination
  /// renders its title and compact bar height remains bounded to <= 40% of the window.
  func testFeatureShellAtLargestDynamicTypeRegularAndCompact() throws {
    let strings = ShellStrings.current

    // Compact 375x600 at AccessibilityXXXL
    let compactShell = AppShellModel()
    let compactSize = CGSize(width: 375, height: 600)
    let compactHost = try present(
      ShellNavigationView(shell: compactShell) { DestinationRootView(destination: $0) },
      size: compactSize,
      sizeClass: .compact,
      contentSizeCategory: .accessibilityExtraExtraExtraLarge,
      style: .light
    )
    XCTAssertNil(find(UISplitViewController.self, in: compactHost))
    for destination in AppDestination.allCases {
      compactShell.select(destination)
      settle()
      let nav = try XCTUnwrap(find(UINavigationController.self, in: compactHost))
      let renderedTitle =
        nav.topViewController?.navigationItem.title ?? nav.navigationBar.topItem?.title
      XCTAssertEqual(renderedTitle, strings.screenTitle(for: destination))
      let navFrame = nav.view.convert(nav.view.bounds, to: nil)
      let barHeight = compactSize.height - navFrame.maxY
      XCTAssertGreaterThanOrEqual(barHeight, 44, "compact AX5 \(destination.rawValue)")
      XCTAssertLessThanOrEqual(
        barHeight,
        compactSize.height * 0.4 + 1,
        "compact AX5 bar must stay <= 40% of window height"
      )
      XCTAssertGreaterThanOrEqual(
        navFrame.height,
        compactSize.height * 0.5,
        "compact AX5 detail area must remain >= 50% of window height"
      )
    }
    attachScreenshot(of: compactHost, name: "hosted-feature-shell-ax5-compact")
    closeWindow()

    // Regular 834x1210 at AccessibilityXXXL
    let regularShell = AppShellModel()
    let regularHost = try present(
      ShellNavigationView(shell: regularShell) { DestinationRootView(destination: $0) },
      size: CGSize(width: 834, height: 1210),
      sizeClass: .regular,
      contentSizeCategory: .accessibilityExtraExtraExtraLarge,
      style: .light
    )
    let split = try XCTUnwrap(find(UISplitViewController.self, in: regularHost))
    XCTAssertFalse(split.isCollapsed)
    for destination in AppDestination.allCases {
      regularShell.select(destination)
      settle()
      let secondary = try XCTUnwrap(split.viewController(for: .secondary))
      let nav = try XCTUnwrap(find(UINavigationController.self, in: secondary))
      let renderedTitle =
        nav.topViewController?.navigationItem.title ?? nav.navigationBar.topItem?.title
      XCTAssertEqual(renderedTitle, strings.screenTitle(for: destination))
    }
    attachScreenshot(of: regularHost, name: "hosted-feature-shell-ax5-regular")
  }

  // MARK: Helpers

  private func present<Content: View>(
    _ view: Content,
    size: CGSize,
    sizeClass: UIUserInterfaceSizeClass,
    contentSizeCategory: UIContentSizeCategory,
    style: UIUserInterfaceStyle
  ) throws -> UIHostingController<Content> {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    let host = UIHostingController(rootView: view)
    host.traitOverrides.horizontalSizeClass = sizeClass
    host.traitOverrides.preferredContentSizeCategory = contentSizeCategory
    host.traitOverrides.userInterfaceStyle = style
    let window = UIWindow(windowScene: scene)
    window.frame = CGRect(origin: .zero, size: size)
    window.rootViewController = host
    window.makeKeyAndVisible()
    self.window = window
    settle()
    return host
  }

  private func closeWindow() {
    window?.isHidden = true
    window?.rootViewController = nil
    window = nil
  }

  private func settle(duration: TimeInterval = 0.25) {
    RunLoop.main.run(until: Date().addingTimeInterval(duration))
    window?.layoutIfNeeded()
  }

  private func find<T: UIViewController>(_ type: T.Type, in root: UIViewController) -> T? {
    if let match = root as? T {
      return match
    }
    for child in root.children {
      if let found = find(type, in: child) {
        return found
      }
    }
    return nil
  }

  private func renderPNG(of host: UIViewController) -> Data? {
    let bounds = host.view.bounds
    let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
      host.view.drawHierarchy(in: bounds, afterScreenUpdates: true)
    }
    return image.pngData()
  }

  private func attachScreenshot(of host: UIViewController, name: String) {
    let bounds = host.view.bounds
    let image = UIGraphicsImageRenderer(bounds: bounds).image { _ in
      host.view.drawHierarchy(in: bounds, afterScreenUpdates: true)
    }
    let attachment = XCTAttachment(image: image)
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
