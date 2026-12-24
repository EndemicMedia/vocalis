import SwiftUI
import UIKit
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport
import XCTest

@testable import Vocalis

/// Hosted tests that render `VocalisCanvas` in a window at iPad full-screen,
/// Stage Manager and Split View sizes (NFR-041, `20-ui-specification.md`,
/// section 5).
///
/// Full-screen iPad simulator XCUITest runs are always `.regular` width, so
/// the compact look is exercised here. Each test checks where the switcher
/// left room for the place, that the selected place follows the shell model,
/// and that nothing leaves the window. Screenshots are attached.
@MainActor
final class ShellLayoutTests: XCTestCase {
  private struct WindowSize {
    let name: String
    let size: CGSize
    let sizeClass: UIUserInterfaceSizeClass
  }

  /// iPad Pro 11-inch full screen and Stage Manager windows: the rail.
  private let regularSizes = [
    WindowSize(name: "portrait", size: CGSize(width: 834, height: 1210), sizeClass: .regular),
    WindowSize(name: "landscape", size: CGSize(width: 1210, height: 834), sizeClass: .regular),
    WindowSize(name: "stage-large", size: CGSize(width: 900, height: 700), sizeClass: .regular),
    WindowSize(name: "stage-short", size: CGSize(width: 1100, height: 520), sizeClass: .regular),
  ]

  /// Narrow Stage Manager windows and Split View: the bottom capsule.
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

  /// The design system, the fakes and the app agree on every identifier.
  func testSharedIdentifiersMatchDesignSystemAndAppShell() {
    for destination in AppDestination.allCases {
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.tab(destination),
        VocalisDesignSystem.ShellAccessibilityID.tab(destination))
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.screen(destination),
        VocalisDesignSystem.ShellAccessibilityID.screen(destination))
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.tab(destination),
        Vocalis.ShellAccessibilityID.tab(destination))
      XCTAssertEqual(
        ShellAccessibilityIdentifiers.screen(destination),
        Vocalis.ShellAccessibilityID.screen(destination))
    }
  }

  func testRegularWindowsShowTheRailBesideEveryPlace() throws {
    for windowSize in regularSizes {
      let shell = AppShellModel()
      let builds = DestinationBuildLog()
      let host = try show(shell: shell, builds: builds, windowSize: windowSize)
      XCTAssertEqual(builds.last, .home, windowSize.name)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(builds.last, destination, "\(windowSize.name) \(destination)")
        try assertRail(in: host, windowSize: windowSize)
        try assertTitle(of: destination, in: host)
      }
      attachScreenshot(of: host, name: "regular-\(windowSize.name)-settings")

      shell.goHome()
      settle()
      XCTAssertEqual(builds.last, .communicate, windowSize.name)
      closeWindow()
    }
  }

  func testCompactWindowsShowTheCapsuleUnderEveryPlace() throws {
    for windowSize in compactSizes {
      let shell = AppShellModel()
      let builds = DestinationBuildLog()
      let host = try show(shell: shell, builds: builds, windowSize: windowSize)

      for destination in AppDestination.allCases {
        shell.select(destination)
        settle()
        XCTAssertEqual(builds.last, destination, "\(windowSize.name) \(destination)")
        try assertBottomSwitcher(in: host, windowSize: windowSize)
        try assertTitle(of: destination, in: host)
      }
      attachScreenshot(of: host, name: "compact-\(windowSize.name)-settings")

      shell.goHome()
      settle()
      XCTAssertEqual(builds.last, .communicate, windowSize.name)
      closeWindow()
    }
  }

  func testRotationAndResizeKeepTheSelectedPlace() throws {
    let shell = AppShellModel()
    let builds = DestinationBuildLog()
    let portrait = regularSizes[0]
    let landscape = regularSizes[1]
    let narrow = compactSizes[0]
    let host = try show(shell: shell, builds: builds, windowSize: portrait)
    shell.select(.history)
    settle()

    resize(host, to: landscape)
    try assertRail(in: host, windowSize: landscape)
    XCTAssertEqual(builds.last, .history)

    resize(host, to: narrow)
    try assertBottomSwitcher(in: host, windowSize: narrow)
    XCTAssertEqual(shell.selectedDestination, .history)
    try assertTitle(of: .history, in: host)
    attachScreenshot(of: host, name: "resize-to-compact-history")

    shell.select(.settings)
    settle()
    resize(host, to: portrait)
    try assertRail(in: host, windowSize: portrait)
    XCTAssertEqual(shell.selectedDestination, .settings)
    try assertTitle(of: .settings, in: host)
    attachScreenshot(of: host, name: "resize-to-regular-settings")
  }

  func testStatusBannerShowsOnlyWhileMessageIsPresented() throws {
    let shell = AppShellModel()
    let builds = DestinationBuildLog()
    let portrait = regularSizes[0]
    let host = try show(shell: shell, builds: builds, windowSize: portrait)
    XCTAssertEqual(builds.bannerBuilds, 0)
    let top = try contentFrame(in: host).minY

    shell.statusPresenter.present(StatusMessage(severity: .error, messageKey: "status.test")) {}
    settle()
    XCTAssertGreaterThan(builds.bannerBuilds, 0)
    // The content moves below the banner instead of sliding under it.
    XCTAssertGreaterThanOrEqual(try contentFrame(in: host).minY, top + 44)
    try assertRail(in: host, windowSize: portrait)
    attachScreenshot(of: host, name: "status-banner-error")

    let banner = UIHostingController(rootView: ShellStatusBar(presenter: shell.statusPresenter))
    let proposal = CGSize(width: 834, height: CGFloat.greatestFiniteMagnitude)
    XCTAssertGreaterThanOrEqual(banner.sizeThatFits(in: proposal).height, 44)

    shell.statusPresenter.dismiss()
    settle()
    XCTAssertEqual(banner.sizeThatFits(in: proposal).height, 0)
    XCTAssertEqual(try contentFrame(in: host).minY, top, accuracy: 0.5)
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
    let view = VocalisCanvas(
      shell: shell,
      content: { destination in
        builds.recordDestination(destination)
        return DestinationRootView(destination: destination)
      },
      statusBanner: { presenter in
        builds.recordBanner()
        return ShellStatusBar(presenter: presenter)
      },
      urgentBoard: { UrgentUnavailableBoard(onClose: $0) }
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

  /// Frame of the place on screen, in window coordinates.
  private func contentFrame(in host: UIViewController) throws -> CGRect {
    let navigation = try XCTUnwrap(find(UINavigationController.self, in: host))
    return navigation.view.convert(navigation.view.bounds, to: nil)
  }

  /// The place sits beside the rail, inside the window, with room for content.
  private func assertRail(
    in host: UIViewController,
    windowSize: WindowSize,
    line: UInt = #line
  ) throws {
    XCTAssertNil(find(UISplitViewController.self, in: host), windowSize.name, line: line)
    XCTAssertNil(find(UITabBarController.self, in: host), windowSize.name, line: line)
    let frame = try contentFrame(in: host)
    XCTAssertGreaterThanOrEqual(
      frame.minX, VocalisTouchTarget.rail, "\(windowSize.name) \(frame)", line: line)
    XCTAssertLessThanOrEqual(frame.maxX, windowSize.size.width + 0.5, windowSize.name, line: line)
    XCTAssertGreaterThanOrEqual(frame.width, 320, windowSize.name, line: line)
  }

  /// The place is full width, above the bottom switcher.
  private func assertBottomSwitcher(
    in host: UIViewController,
    windowSize: WindowSize,
    line: UInt = #line
  ) throws {
    XCTAssertNil(find(UITabBarController.self, in: host), windowSize.name, line: line)
    let frame = try contentFrame(in: host)
    XCTAssertEqual(frame.minX, 0, accuracy: 0.5, windowSize.name, line: line)
    XCTAssertEqual(frame.width, windowSize.size.width, accuracy: 0.5, line: line)
    let below = windowSize.size.height - frame.maxY
    XCTAssertGreaterThanOrEqual(
      below, VocalisTouchTarget.talk, "\(windowSize.name) \(frame)", line: line)
    XCTAssertGreaterThanOrEqual(
      frame.height, windowSize.size.height * 0.5, "\(windowSize.name) \(frame)", line: line)
  }

  private func assertTitle(
    of destination: AppDestination,
    in host: UIViewController,
    line: UInt = #line
  ) throws {
    let navigation = try XCTUnwrap(find(UINavigationController.self, in: host))
    XCTAssertEqual(
      navigation.topViewController?.navigationItem.title
        ?? navigation.navigationBar.topItem?.title,
      ShellStrings.current.screenTitle(for: destination),
      line: line)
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
