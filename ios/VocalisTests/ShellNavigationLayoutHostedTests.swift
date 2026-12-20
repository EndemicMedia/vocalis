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
  /// visits all five destinations and returns to Communicate without container breakage.
  func testFeatureShellSidebarNavigatesAllDestinationsAndReturnsHome() throws {
    for spec in regularSpecs {
      let shell = AppShellModel()
      let host = try showFeatureShell(shell: shell, spec: spec)

      let split = try XCTUnwrap(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertFalse(split.isCollapsed, spec.name)
      XCTAssertEqual(split.displayMode, .oneBesideSecondary, spec.name)
      XCTAssertNil(find(UITabBarController.self, in: host), spec.name)
      XCTAssertEqual(shell.selectedDestination, .communicate, spec.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(shell.selectedDestination, destination, "\(spec.name) \(destination)")
        XCTAssertEqual(split.displayMode, .oneBesideSecondary, "\(spec.name) \(destination)")
      }

      shell.goHome()
      settle()
      XCTAssertEqual(shell.selectedDestination, .communicate, spec.name)
      closeWindow()
    }
  }

  /// Compact width navigation with `ShellNavigationView` + `DestinationRootView` uses
  /// `ShellBottomBar` (no split view, no system `UITabBarController`), visits all five
  /// destinations, and returns to Communicate.
  func testFeatureShellCompactBarNavigatesAllDestinationsAndReturnsHome() throws {
    for spec in compactSpecs {
      let shell = AppShellModel()
      let host = try showFeatureShell(shell: shell, spec: spec)

      XCTAssertNil(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertNil(find(UITabBarController.self, in: host), spec.name)
      XCTAssertEqual(shell.selectedDestination, .communicate, spec.name)

      let bounds = CGRect(origin: .zero, size: spec.size)
      XCTAssertEqual(host.view.frame.size, bounds.size, spec.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(shell.selectedDestination, destination, "\(spec.name) \(destination)")
        XCTAssertNil(find(UISplitViewController.self, in: host), "\(spec.name) \(destination)")
      }

      shell.goHome()
      settle()
      XCTAssertEqual(shell.selectedDestination, .communicate, spec.name)
      closeWindow()
    }
  }

  /// Resizing `ShellNavigationView` + `DestinationRootView` across regular (sidebar)
  /// and compact (`ShellBottomBar`) size classes preserves the selected destination.
  func testFeatureShellPreservesSelectionAcrossSidebarAndCompactResize() throws {
    let shell = AppShellModel()
    let regular = regularSpecs[1]
    let compact = compactSpecs[1]
    let host = try showFeatureShell(shell: shell, spec: regular)

    shell.select(.personalize)
    settle()
    XCTAssertNotNil(find(UISplitViewController.self, in: host))
    XCTAssertEqual(shell.selectedDestination, .personalize)

    resize(host, to: compact)
    XCTAssertNil(find(UISplitViewController.self, in: host))
    XCTAssertNil(find(UITabBarController.self, in: host))
    XCTAssertEqual(shell.selectedDestination, .personalize)

    shell.select(.settings)
    settle()
    XCTAssertEqual(shell.selectedDestination, .settings)

    resize(host, to: regular)
    let split = try XCTUnwrap(find(UISplitViewController.self, in: host))
    XCTAssertFalse(split.isCollapsed)
    XCTAssertEqual(shell.selectedDestination, .settings)

    shell.goHome()
    settle()
    XCTAssertEqual(shell.selectedDestination, .communicate)
  }

  /// Compact width navigation in the currently wired `VocalisShellView` exposes all five
  /// destinations in the bottom tab bar and returns cleanly to Communicate.
  func testAppShellCompactLayoutVisitsAllDestinationsAndReturnsHome() throws {
    for spec in compactSpecs {
      let shell = AppShellModel()
      let host = try showAppShell(shell: shell, spec: spec)

      let tabs = try XCTUnwrap(find(UITabBarController.self, in: host), spec.name)
      XCTAssertNil(find(UISplitViewController.self, in: host), spec.name)
      XCTAssertEqual(tabs.viewControllers?.count, AppDestination.allCases.count, spec.name)

      for (expectedIndex, destination) in AppDestination.allCases.enumerated() {
        shell.select(destination)
        settle()
        XCTAssertEqual(tabs.selectedIndex, expectedIndex, "\(spec.name) \(destination)")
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
    spec: WindowSpec
  ) throws -> UIViewController {
    let view = ShellNavigationView(shell: shell) { destination in
      DestinationRootView(destination: destination)
    }
    return try present(view, spec: spec)
  }

  private func showAppShell(
    shell: AppShellModel,
    spec: WindowSpec
  ) throws -> UIViewController {
    let view = VocalisShellView(
      shell: shell,
      destination: { destination in
        ShellPlaceholderScreen(destination: destination, isTestMode: true)
      },
      statusBanner: { presenter in
        ShellStatusBar(presenter: presenter)
      }
    )
    return try present(view, spec: spec)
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
