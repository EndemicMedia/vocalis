import SwiftUI
import UIKit
import VocalisContracts
import VocalisFeatures
import XCTest

@testable import Vocalis

/// Hosted tests that render `VocalisShellView` in a window at iPad full-screen,
/// Stage Manager and Split View sizes (V1-T03, NFR-041).
///
/// Each test checks the container the layout policy picks, that the selected
/// destination follows the shell model, and that nothing overlaps or leaves
/// the window. Screenshots are attached for visual review.
@MainActor
final class ShellLayoutTests: XCTestCase {
  private struct WindowSize {
    let name: String
    let size: CGSize
    let sizeClass: UIUserInterfaceSizeClass
  }

  /// iPad Pro 11-inch full screen and Stage Manager windows; regular width.
  private let regularSizes = [
    WindowSize(name: "portrait", size: CGSize(width: 834, height: 1210), sizeClass: .regular),
    WindowSize(name: "landscape", size: CGSize(width: 1210, height: 834), sizeClass: .regular),
    WindowSize(name: "stage-large", size: CGSize(width: 900, height: 700), sizeClass: .regular),
    WindowSize(name: "stage-short", size: CGSize(width: 1100, height: 520), sizeClass: .regular),
  ]

  /// Narrow Stage Manager windows and Split View; compact width.
  private let compactSizes = [
    WindowSize(name: "stage-narrow", size: CGSize(width: 500, height: 700), sizeClass: .compact),
    WindowSize(name: "stage-min", size: CGSize(width: 375, height: 600), sizeClass: .compact),
    WindowSize(name: "split-third", size: CGSize(width: 320, height: 834), sizeClass: .compact),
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

  func testLayoutFollowsHorizontalSizeClass() {
    XCTAssertEqual(ShellLayout(horizontalSizeClass: .regular), .sidebar)
    XCTAssertEqual(ShellLayout(horizontalSizeClass: .compact), .tabs)
    XCTAssertEqual(ShellLayout(horizontalSizeClass: nil), .sidebar)
  }

  func testRegularWindowsShowSidebarBesideEverySelectedDestination() throws {
    for windowSize in regularSizes {
      let shell = AppShellModel()
      let builds = DestinationBuildLog()
      let host = try show(shell: shell, builds: builds, windowSize: windowSize)
      XCTAssertNil(find(UITabBarController.self, in: host), windowSize.name)
      try assertSidebarBesideDetail(in: host, windowSize: windowSize)
      XCTAssertEqual(builds.last, .home, windowSize.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(builds.last, destination, "\(windowSize.name) \(destination)")
        try assertSidebarBesideDetail(in: host, windowSize: windowSize)
      }
      attachScreenshot(of: host, name: "regular-\(windowSize.name)-settings")

      shell.goHome()
      settle()
      XCTAssertEqual(builds.last, .communicate, windowSize.name)
      closeWindow()
    }
  }

  func testCompactWindowsShowBottomTabBarWithEveryDestination() throws {
    for windowSize in compactSizes {
      let shell = AppShellModel()
      let host = try show(shell: shell, builds: DestinationBuildLog(), windowSize: windowSize)
      XCTAssertNil(find(UISplitViewController.self, in: host), windowSize.name)
      let tabs = try XCTUnwrap(find(UITabBarController.self, in: host), windowSize.name)
      XCTAssertEqual(tabs.viewControllers?.count, AppDestination.allCases.count, windowSize.name)
      assertTabBarAtBottom(of: tabs, windowSize: windowSize)
      XCTAssertEqual(tabs.selectedIndex, index(of: .home), windowSize.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(
          tabs.selectedIndex,
          index(of: destination),
          "\(windowSize.name) \(destination)"
        )
        assertTabBarAtBottom(of: tabs, windowSize: windowSize)
      }
      attachScreenshot(of: host, name: "compact-\(windowSize.name)-settings")

      shell.goHome()
      settle()
      XCTAssertEqual(tabs.selectedIndex, index(of: .communicate), windowSize.name)
      closeWindow()
    }
  }

  func testRotationKeepsSidebarAndSelection() throws {
    let shell = AppShellModel()
    let builds = DestinationBuildLog()
    let portrait = regularSizes[0]
    let landscape = regularSizes[1]
    let host = try show(shell: shell, builds: builds, windowSize: portrait)
    shell.select(.phrases)
    settle()

    resize(host, to: landscape)
    try assertSidebarBesideDetail(in: host, windowSize: landscape)
    XCTAssertEqual(shell.selectedDestination, .phrases)
    XCTAssertEqual(builds.last, .phrases)

    resize(host, to: portrait)
    try assertSidebarBesideDetail(in: host, windowSize: portrait)
    XCTAssertEqual(shell.selectedDestination, .phrases)
    XCTAssertEqual(builds.last, .phrases)
  }

  func testResizeAcrossSizeClassesKeepsSelection() throws {
    let shell = AppShellModel()
    let builds = DestinationBuildLog()
    let wide = regularSizes[1]
    let narrow = compactSizes[0]
    let host = try show(shell: shell, builds: builds, windowSize: wide)
    shell.select(.history)
    settle()

    resize(host, to: narrow)
    let tabs = try XCTUnwrap(find(UITabBarController.self, in: host))
    XCTAssertNil(find(UISplitViewController.self, in: host))
    XCTAssertEqual(tabs.selectedIndex, index(of: .history))
    assertTabBarAtBottom(of: tabs, windowSize: narrow)
    attachScreenshot(of: host, name: "resize-to-compact-history")

    shell.select(.settings)
    settle()
    resize(host, to: wide)
    XCTAssertNil(find(UITabBarController.self, in: host))
    try assertSidebarBesideDetail(in: host, windowSize: wide)
    XCTAssertEqual(shell.selectedDestination, .settings)
    XCTAssertEqual(builds.last, .settings)
    attachScreenshot(of: host, name: "resize-to-regular-settings")
  }

  func testStatusBannerShowsOnlyWhileMessageIsPresented() throws {
    let shell = AppShellModel()
    let builds = DestinationBuildLog()
    let portrait = regularSizes[0]
    let host = try show(shell: shell, builds: builds, windowSize: portrait)
    XCTAssertEqual(builds.bannerBuilds, 0)
    XCTAssertEqual(try containerTop(in: host), 0, accuracy: 0.5)

    shell.statusPresenter.present(StatusMessage(severity: .error, messageKey: "status.test")) {}
    settle()
    XCTAssertGreaterThan(builds.bannerBuilds, 0)
    // The container moves below the banner instead of sliding under it.
    XCTAssertGreaterThanOrEqual(try containerTop(in: host), 44)
    try assertSidebarBesideDetail(in: host, windowSize: portrait)
    attachScreenshot(of: host, name: "status-banner-error")

    let banner = UIHostingController(rootView: ShellStatusBar(presenter: shell.statusPresenter))
    let proposal = CGSize(width: 834, height: CGFloat.greatestFiniteMagnitude)
    XCTAssertGreaterThanOrEqual(banner.sizeThatFits(in: proposal).height, 44)

    shell.statusPresenter.dismiss()
    settle()
    XCTAssertEqual(banner.sizeThatFits(in: proposal).height, 0)
    XCTAssertEqual(try containerTop(in: host), 0, accuracy: 0.5)
  }

  // MARK: Helpers

  private func show(
    shell: AppShellModel,
    builds: DestinationBuildLog,
    windowSize: WindowSize
  ) throws -> UIViewController {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    let view = VocalisShellView(
      shell: shell,
      destination: { destination in
        builds.recordDestination(destination)
        return DestinationRootView(destination: destination)
      },
      statusBanner: { presenter in
        builds.recordBanner()
        return ShellStatusBar(presenter: presenter)
      }
    )
    let host = UIHostingController(rootView: view)
    host.traitOverrides.horizontalSizeClass = windowSize.sizeClass
    let window = UIWindow(windowScene: scene)
    window.frame = CGRect(origin: .zero, size: windowSize.size)
    window.rootViewController = host
    window.isHidden = false
    self.window = window
    settle()
    return host
  }

  private func resize(_ host: UIViewController, to windowSize: WindowSize) {
    host.traitOverrides.horizontalSizeClass = windowSize.sizeClass
    window?.frame = CGRect(origin: .zero, size: windowSize.size)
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

  private func index(of destination: AppDestination) -> Int {
    AppDestination.allCases.firstIndex(of: destination) ?? -1
  }

  /// The sidebar and the destination sit side by side, inside the window,
  /// with room for content.
  private func assertSidebarBesideDetail(
    in host: UIViewController,
    windowSize: WindowSize,
    line: UInt = #line
  ) throws {
    let name = windowSize.name
    let split = try XCTUnwrap(find(UISplitViewController.self, in: host), name, line: line)
    XCTAssertFalse(split.isCollapsed, name, line: line)
    XCTAssertEqual(split.displayMode, .oneBesideSecondary, name, line: line)
    let sidebar = try XCTUnwrap(split.viewController(for: .primary)?.view, name, line: line)
    let detail = try XCTUnwrap(split.viewController(for: .secondary)?.view, name, line: line)
    let bounds = CGRect(origin: .zero, size: windowSize.size)
    let sidebarFrame = sidebar.convert(sidebar.bounds, to: nil)
    let detailFrame = detail.convert(detail.bounds, to: nil)
    // iPadOS 18 extends the sidebar view past the leading edge, so check the
    // part inside the window.
    let visibleSidebar = sidebarFrame.intersection(bounds)
    XCTAssertGreaterThanOrEqual(visibleSidebar.width, 200, "\(name) \(sidebarFrame)", line: line)
    XCTAssertLessThanOrEqual(sidebarFrame.maxX, bounds.maxX, name, line: line)
    XCTAssertLessThanOrEqual(detailFrame.maxX, bounds.maxX + 0.5, name, line: line)
    // The split view children live in different coordinate spaces, so only the
    // trailing-edge distance is meaningful: it proves the detail reaches at
    // least 320 pt past the sidebar.
    XCTAssertGreaterThanOrEqual(
      detailFrame.maxX - sidebarFrame.maxX,
      320,
      "\(name): detail narrower than 320 pt beside the sidebar",
      line: line
    )
  }

  /// The tab bar is visible along the bottom edge and inside the window.
  private func assertTabBarAtBottom(
    of tabs: UITabBarController,
    windowSize: WindowSize,
    line: UInt = #line
  ) {
    let name = windowSize.name
    let bounds = CGRect(origin: .zero, size: windowSize.size)
    let frame = tabs.tabBar.convert(tabs.tabBar.bounds, to: nil)
    XCTAssertFalse(tabs.tabBar.isHidden, name, line: line)
    XCTAssertFalse(tabs.isTabBarHidden, name, line: line)
    XCTAssertTrue(bounds.contains(frame.integral), "\(name) \(frame)", line: line)
    XCTAssertEqual(frame.maxY, bounds.maxY, accuracy: 0.5, name, line: line)
    XCTAssertGreaterThanOrEqual(frame.height, 44, name, line: line)
  }

  /// Top edge of the navigation container in window coordinates.
  private func containerTop(in host: UIViewController) throws -> CGFloat {
    let split = try XCTUnwrap(find(UISplitViewController.self, in: host))
    return split.view.convert(split.view.bounds, to: nil).minY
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

/// Records which destinations and banners the shell asked its builders for.
@MainActor
private final class DestinationBuildLog {
  private(set) var last: AppDestination?
  private(set) var bannerBuilds = 0

  func recordDestination(_ destination: AppDestination) {
    last = destination
  }

  func recordBanner() {
    bannerBuilds += 1
  }
}
