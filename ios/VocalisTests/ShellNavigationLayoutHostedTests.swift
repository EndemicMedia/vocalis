import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted tests for E2E-01 sidebar and compact navigation layouts using shared
/// identifiers from `VocalisTestSupport` and `VocalisDesignSystem`.
///
/// Full-screen iPad simulator XCUITest runs are always `.regular` width, so
/// compact layouts (narrow Stage Manager / Split View) are exercised here in
/// real `UIWindow` hosts alongside regular sidebar layouts, covering both the
/// V1-T06/V1-T07 `ShellNavigationView` + `DestinationRootView` composition and
/// the currently wired `VocalisShellView`.
@MainActor
final class ShellNavigationLayoutHostedTests: XCTestCase {
  private struct WindowSpec {
    let name: String
    let size: CGSize
    let sizeClass: UIUserInterfaceSizeClass
  }

  private let regularSpecs = [
    WindowSpec(name: "portrait", size: CGSize(width: 834, height: 1210), sizeClass: .regular),
    WindowSpec(name: "landscape", size: CGSize(width: 1210, height: 834), sizeClass: .regular),
  ]

  private let compactSpecs = [
    WindowSpec(name: "stage-narrow", size: CGSize(width: 500, height: 700), sizeClass: .compact),
    WindowSpec(name: "stage-min", size: CGSize(width: 375, height: 600), sizeClass: .compact),
    WindowSpec(name: "split-third", size: CGSize(width: 320, height: 834), sizeClass: .compact),
  ]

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

  /// Cross-target drift guard: `VocalisTestSupport`, `VocalisDesignSystem`, and the
  /// app shell agree on every `tab-*` and `screen-*` identifier.
  func testSharedIdentifiersMatchDesignSystemAndAppShell() {
    for destination in AppDestination.allCases {
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.tab(destination),
        VocalisDesignSystem.ShellAccessibilityID.tab(destination)
      )
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.screen(destination),
        VocalisDesignSystem.ShellAccessibilityID.screen(destination)
      )
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.tab(destination),
        Vocalis.ShellAccessibilityID.tab(destination)
      )
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.screen(destination),
        Vocalis.ShellAccessibilityID.screen(destination)
      )
    }
  }

  /// Sidebar (regular width) navigation with `ShellNavigationView` + `DestinationRootView`
  /// renders the split view and updates the rendered destination view and navigation title
  /// for every destination, then returns to Communicate.
  func testFeatureShellSidebarNavigatesAllDestinationsAndReturnsHome() throws {
    let strings = ShellStrings.current
    for spec in regularSpecs {
      let shell = AppShellModel()
      let builds = HostedDestinationLog()
      let host = try showFeatureShell(shell: shell, builds: builds, spec: spec)

      let split = try XCTUnwrap(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertFalse(split.isCollapsed, spec.name)
      XCTAssertEqual(split.displayMode, .oneBesideSecondary, spec.name)
      XCTAssertNil(find(UITabBarController.self, in: host), spec.name)
      XCTAssertEqual(builds.last, .communicate, spec.name)
      try assertRenderedDestination(.communicate, in: host, strings: strings, context: spec.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(builds.last, destination, "\(spec.name) \(destination)")
        XCTAssertEqual(split.displayMode, .oneBesideSecondary, "\(spec.name) \(destination)")
        try assertRenderedDestination(
          destination,
          in: host,
          strings: strings,
          context: "\(spec.name) \(destination)"
        )
      }

      shell.goHome()
      settle()
      XCTAssertEqual(builds.last, .communicate, spec.name)
      try assertRenderedDestination(.communicate, in: host, strings: strings, context: spec.name)
      closeWindow()
    }
  }

  /// Compact width navigation with `ShellNavigationView` + `DestinationRootView` renders
  /// `ShellBottomBar` below the destination `NavigationStack` (no split view, no system
  /// `UITabBarController`), leaves at least 44 pt for the bottom bar and visible room for
  /// content, and updates rendered destination content and navigation title for all five
  /// destinations before returning to Communicate.
  func testFeatureShellCompactBarNavigatesAllDestinationsAndReturnsHome() throws {
    let strings = ShellStrings.current
    for spec in compactSpecs {
      let shell = AppShellModel()
      let builds = HostedDestinationLog()
      let host = try showFeatureShell(shell: shell, builds: builds, spec: spec)

      XCTAssertNil(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertNil(find(UITabBarController.self, in: host), spec.name)
      XCTAssertEqual(builds.last, .communicate, spec.name)
      try assertCompactBarLayoutAndDestination(
        .communicate,
        in: host,
        spec: spec,
        strings: strings
      )

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(builds.last, destination, "\(spec.name) \(destination)")
        XCTAssertNil(find(UISplitViewController.self, in: host), "\(spec.name) \(destination)")
        try assertCompactBarLayoutAndDestination(
          destination,
          in: host,
          spec: spec,
          strings: strings
        )
      }

      shell.goHome()
      settle()
      XCTAssertEqual(builds.last, .communicate, spec.name)
      try assertCompactBarLayoutAndDestination(
        .communicate,
        in: host,
        spec: spec,
        strings: strings
      )
      closeWindow()
    }
  }

  /// Resizing `ShellNavigationView` + `DestinationRootView` across regular (sidebar)
  /// and compact (`ShellBottomBar`) size classes preserves the rendered destination.
  func testFeatureShellPreservesSelectionAcrossSidebarAndCompactResize() throws {
    let strings = ShellStrings.current
    let shell = AppShellModel()
    let builds = HostedDestinationLog()
    let regular = regularSpecs[1]
    let compact = compactSpecs[1]
    let host = try showFeatureShell(shell: shell, builds: builds, spec: regular)

    shell.select(.personalize)
    settle()
    XCTAssertNotNil(find(UISplitViewController.self, in: host))
    XCTAssertEqual(builds.last, .personalize)
    try assertRenderedDestination(.personalize, in: host, strings: strings, context: "regular")

    resize(host, to: compact)
    XCTAssertNil(find(UISplitViewController.self, in: host))
    XCTAssertNil(find(UITabBarController.self, in: host))
    XCTAssertEqual(builds.last, .personalize)
    try assertCompactBarLayoutAndDestination(
      .personalize,
      in: host,
      spec: compact,
      strings: strings
    )

    shell.select(.settings)
    settle()
    XCTAssertEqual(builds.last, .settings)
    try assertCompactBarLayoutAndDestination(
      .settings,
      in: host,
      spec: compact,
      strings: strings
    )

    resize(host, to: regular)
    let split = try XCTUnwrap(find(UISplitViewController.self, in: host))
    XCTAssertFalse(split.isCollapsed)
    XCTAssertEqual(builds.last, .settings)
    try assertRenderedDestination(.settings, in: host, strings: strings, context: "regular-return")

    shell.goHome()
    settle()
    XCTAssertEqual(builds.last, .communicate)
    try assertRenderedDestination(.communicate, in: host, strings: strings, context: "home")
  }

  /// Compact width navigation in the currently wired `VocalisShellView` exposes all five
  /// destinations in the bottom tab bar and updates both `selectedIndex` and rendered
  /// destination content on return to Communicate.
  func testAppShellCompactLayoutVisitsAllDestinationsAndReturnsHome() throws {
    for spec in compactSpecs {
      let shell = AppShellModel()
      let builds = HostedDestinationLog()
      let host = try showAppShell(shell: shell, builds: builds, spec: spec)

      let tabs = try XCTUnwrap(find(UITabBarController.self, in: host), spec.name)
      XCTAssertNil(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertEqual(tabs.viewControllers?.count, AppDestination.allCases.count, spec.name)

      for (expectedIndex, destination) in AppDestination.allCases.enumerated() {
        shell.select(destination)
        settle()
        XCTAssertEqual(tabs.selectedIndex, expectedIndex, "\(spec.name) \(destination)")
        XCTAssertTrue(
          builds.visited.contains(destination),
          "\(spec.name): expected rendered content for \(destination)"
        )
      }

      shell.goHome()
      settle()
      XCTAssertEqual(tabs.selectedIndex, 0, spec.name)
      closeWindow()
    }
  }

  // MARK: Helpers

  private func showFeatureShell(
    shell: AppShellModel,
    builds: HostedDestinationLog,
    spec: WindowSpec
  ) throws -> UIViewController {
    let view = ShellNavigationView(shell: shell) { destination in
      builds.record(destination)
      return DestinationRootView(destination: destination)
    }
    return try present(view, spec: spec)
  }

  private func showAppShell(
    shell: AppShellModel,
    builds: HostedDestinationLog,
    spec: WindowSpec
  ) throws -> UIViewController {
    let view = VocalisShellView(
      shell: shell,
      destination: { destination in
        builds.record(destination)
        return ShellPlaceholderScreen(destination: destination, isTestMode: true)
      },
      statusBanner: { presenter in
        ShellStatusBar(presenter: presenter)
      }
    )
    return try present(view, spec: spec)
  }

  /// Verifies the rendered `NavigationStack` inside `ShellScreenContainer` displays the
  /// expected localized screen title and has a non-empty rendered content frame.
  private func assertRenderedDestination(
    _ destination: AppDestination,
    in host: UIViewController,
    strings: ShellStrings,
    context: String,
    file: StaticString = #filePath,
    line: UInt = #line
  ) throws {
    let nav = try XCTUnwrap(
      findDetailNavigationController(in: host),
      "\(context): detail UINavigationController not found",
      file: file,
      line: line
    )
    let expectedTitle = strings.screenTitle(for: destination)
    let renderedTitle =
      nav.topViewController?.navigationItem.title ?? nav.navigationBar.topItem?.title
    XCTAssertEqual(
      renderedTitle,
      expectedTitle,
      "\(context): expected rendered screen title '\(expectedTitle)'",
      file: file,
      line: line
    )
    let navFrame = nav.view.convert(nav.view.bounds, to: nil)
    XCTAssertGreaterThan(
      navFrame.width, 0, "\(context): detail width must be > 0", file: file, line: line)
    XCTAssertGreaterThan(
      navFrame.height, 0, "\(context): detail height must be > 0", file: file, line: line)
  }

  /// Verifies compact `ShellNavigationView` places the rendered destination `NavigationStack`
  /// above `ShellBottomBar`, reserving at least a 44 pt bottom bar strip while keeping the
  /// content area visible and titled for `destination`.
  private func assertCompactBarLayoutAndDestination(
    _ destination: AppDestination,
    in host: UIViewController,
    spec: WindowSpec,
    strings: ShellStrings,
    file: StaticString = #filePath,
    line: UInt = #line
  ) throws {
    let context = "\(spec.name) \(destination.rawValue)"
    try assertRenderedDestination(
      destination,
      in: host,
      strings: strings,
      context: context,
      file: file,
      line: line
    )
    let nav = try XCTUnwrap(
      findDetailNavigationController(in: host),
      "\(context): compact detail UINavigationController not found",
      file: file,
      line: line
    )
    let navFrame = nav.view.convert(nav.view.bounds, to: nil)
    let barHeight = spec.size.height - navFrame.maxY
    XCTAssertGreaterThanOrEqual(
      barHeight,
      44,
      "\(context): expected ShellBottomBar height >= 44 pt below detail (got \(barHeight))",
      file: file,
      line: line
    )
    XCTAssertLessThanOrEqual(
      barHeight,
      spec.size.height * 0.4 + 1,
      "\(context): expected ShellBottomBar height <= 40% of window (got \(barHeight))",
      file: file,
      line: line
    )
    XCTAssertGreaterThanOrEqual(
      navFrame.height,
      spec.size.height * 0.5,
      "\(context): expected detail content area to remain visible above bottom bar",
      file: file,
      line: line
    )
  }

  /// Returns the detail `UINavigationController` (secondary column in a split view, or
  /// the sole navigation controller in compact `ShellNavigationView`).
  private func findDetailNavigationController(in root: UIViewController) -> UINavigationController?
  {
    if let split = find(UISplitViewController.self, in: root),
      let secondary = split.viewController(for: .secondary)
    {
      return find(UINavigationController.self, in: secondary)
    }
    return find(UINavigationController.self, in: root)
  }

  private func present<Content: View>(
    _ view: Content,
    spec: WindowSpec
  ) throws -> UIViewController {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    let host = UIHostingController(rootView: view)
    host.traitOverrides.horizontalSizeClass = spec.sizeClass
    let window = UIWindow(windowScene: scene)
    window.frame = CGRect(origin: .zero, size: spec.size)
    window.rootViewController = host
    window.isHidden = false
    self.window = window
    settle()
    return host
  }

  private func resize(_ host: UIViewController, to spec: WindowSpec) {
    host.traitOverrides.horizontalSizeClass = spec.sizeClass
    window?.frame = CGRect(origin: .zero, size: spec.size)
    settle()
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
}

/// Records destinations built by a hosted shell's destination closure.
@MainActor
private final class HostedDestinationLog {
  private(set) var last: AppDestination?
  private(set) var visited: Set<AppDestination> = []

  func record(_ destination: AppDestination) {
    last = destination
    visited.insert(destination)
  }
}
