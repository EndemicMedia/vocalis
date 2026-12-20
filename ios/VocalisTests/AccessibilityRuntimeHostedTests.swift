import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted simulator tests covering V1-T11 accessibility runtime checks that require
/// in-process presenter state or compact/AX5 trait overrides without modifying app source:
/// - V1-T08 `StatusBannerHost` / `StatusBannerIdentifier` and interim `ShellStatusBar`
///   identifier stability, severity semantics, VoiceOver label updates, and immediate
///   appear/replace/dismiss with animations disabled (Reduce Motion path).
/// - Largest Dynamic Type (`accessibilityExtraExtraExtraLarge`) layout on `StatusBannerHost`,
///   `ShellStatusBar`, and `ShellNavigationView` + `DestinationRootView` across regular and
///   compact iPad windows.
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
  /// presents all four severities, checks VoiceOver announcement content updates on
  /// message replacement, and verifies immediate Retry/Dismiss lifecycle.
  func testStatusBannerHostRendersAllSeveritiesAndUpdatesContentForVoiceOver() throws {
    let presenter = AppStatusPresenter()
    let binding = StatusBannerBinding(presenter: presenter)
    let host = try present(
      StatusBannerHost(presenter: presenter),
      size: CGSize(width: 834, height: 260),
      sizeClass: .regular,
      contentSizeCategory: .large,
      style: .light
    )
    let proposal = CGSize(width: 834, height: CGFloat.greatestFiniteMagnitude)
    let emptyHeight = host.sizeThatFits(in: proposal).height
    XCTAssertLessThanOrEqual(
      emptyHeight,
      host.view.safeAreaInsets.top + host.view.safeAreaInsets.bottom + 1,
      "Expected hidden StatusBannerHost to contribute zero height beyond window safe-area insets"
    )

    var seenAnnouncements: Set<String> = []
    var seenSymbols: Set<String> = []
    var previousID: StatusMessage.ID?

    for fixture in ShellFixtures.allMessages {
      presenter.present(fixture, retry: nil)
      settle()

      let content = try XCTUnwrap(binding.content)
      XCTAssertEqual(content.severity, fixture.severity)
      XCTAssertNotEqual(content.messageID, previousID)
      previousID = content.messageID
      XCTAssertTrue(
        content.accessibilityLabel.hasPrefix("\(content.severityLabel). "),
        "Expected VoiceOver label to begin with severity label: \(content.accessibilityLabel)"
      )
      XCTAssertEqual(content.announcement, content.accessibilityLabel)
      XCTAssertFalse(content.showsRetry)
      seenAnnouncements.insert(content.announcement)
      seenSymbols.insert(content.symbolName)

      let fitted = host.sizeThatFits(in: proposal)
      XCTAssertGreaterThanOrEqual(
        fitted.height,
        emptyHeight + 44,
        "Expected StatusBannerHost content height >= 44 pt for \(fixture.severity.rawValue)"
      )
      XCTAssertLessThanOrEqual(fitted.width, 834 + 1)
    }

    XCTAssertEqual(seenAnnouncements.count, StatusSeverity.allCases.count)
    XCTAssertEqual(seenSymbols.count, StatusSeverity.allCases.count)

    var retryCount = 0
    presenter.present(ShellFixtures.errorMessage) {
      retryCount += 1
    }
    settle()
    let retryContent = try XCTUnwrap(binding.content)
    XCTAssertTrue(retryContent.showsRetry)
    binding.retry(messageID: retryContent.messageID)
    settle()
    XCTAssertEqual(retryCount, 1)
    XCTAssertNil(binding.content)
    XCTAssertEqual(host.sizeThatFits(in: proposal).height, emptyHeight, accuracy: 0.5)

    presenter.present(ShellFixtures.warningMessage, retry: nil)
    settle()
    let dismissContent = try XCTUnwrap(binding.content)
    binding.dismiss(messageID: dismissContent.messageID)
    settle()
    XCTAssertNil(binding.content)
    XCTAssertEqual(host.sizeThatFits(in: proposal).height, emptyHeight, accuracy: 0.5)
  }

  /// Renders V1-T08 `StatusBannerHost` at largest Dynamic Type (`AccessibilityXXXL`)
  /// in dark regular and light compact windows with animations disabled (Reduce Motion path),
  /// verifying immediate appearance, non-overflowing width, and immediate dismissal.
  func testStatusBannerHostAtLargestDynamicTypeAndDarkAppearance() throws {
    let cases:
      [(
        name: String, size: CGSize, sizeClass: UIUserInterfaceSizeClass, style: UIUserInterfaceStyle
      )] = [
        ("ax5-dark-regular", CGSize(width: 834, height: 420), .regular, .dark),
        ("ax5-light-compact", CGSize(width: 375, height: 480), .compact, .light),
      ]

    for item in cases {
      let presenter = AppStatusPresenter()
      let host = try present(
        StatusBannerHost(presenter: presenter)
          .vocalisPadding()
          .vocalisBackground(.background),
        size: item.size,
        sizeClass: item.sizeClass,
        contentSizeCategory: .accessibilityExtraExtraExtraLarge,
        style: item.style
      )

      presenter.present(ShellFixtures.errorMessage, retry: {})
      settle()

      let proposal = CGSize(width: item.size.width, height: CGFloat.greatestFiniteMagnitude)
      let shownSize = host.sizeThatFits(in: proposal)
      XCTAssertGreaterThanOrEqual(shownSize.height, 88, item.name)
      XCTAssertLessThanOrEqual(shownSize.width, item.size.width + 1, item.name)
      attachScreenshot(of: host, name: "hosted-status-banner-\(item.name)")

      presenter.dismiss()
      settle()
      let hiddenSize = host.sizeThatFits(in: proposal)
      XCTAssertLessThan(hiddenSize.height, shownSize.height, item.name)
      closeWindow()
    }
  }

  /// Renders the currently wired `VocalisShellView` + `ShellStatusBar` at largest Dynamic Type
  /// (`AccessibilityXXXL`), verifying the status banner pushes shell content down without
  /// overlapping and restores top alignment immediately upon dismiss.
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
    window.isHidden = false
    self.window = window
    settle()
    return host
  }

  private func closeWindow() {
    window?.isHidden = true
    window?.rootViewController = nil
    window = nil
  }

  private func settle() {
    RunLoop.main.run(until: Date().addingTimeInterval(0.2))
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
