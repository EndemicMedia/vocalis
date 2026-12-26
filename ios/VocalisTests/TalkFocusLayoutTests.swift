import SwiftUI
import UIKit
import VocalisContracts
import VocalisConversation
import XCTest

@testable import VocalisFeatures

/// Focus at the window sizes of `20` section 5: nothing is wider than the
/// window. Screenshots are attached.
@MainActor
final class TalkFocusLayoutTests: XCTestCase {
  private let sizes: [CGSize] = [
    CGSize(width: 834, height: 1210), CGSize(width: 1210, height: 834),
    CGSize(width: 1366, height: 1024), CGSize(width: 900, height: 700),
    CGSize(width: 1100, height: 520), CGSize(width: 500, height: 700),
    CGSize(width: 375, height: 600), CGSize(width: 320, height: 834),
  ]

  /// An iPad upright has one row of buttons, so the answers end above the dock.
  func testTheDockIsOneRowOnAnIPadAndWrapsWhenNarrowOrLarge() {
    XCTAssertEqual(TalkButtonRow(width: 710, isAccessibilitySize: false), .stacked)
    XCTAssertEqual(TalkButtonRow(width: 1086, isAccessibilitySize: false), .sideBySide)
    XCTAssertEqual(TalkButtonRow(width: 500, isAccessibilitySize: false), .wrapping)
    XCTAssertEqual(TalkButtonRow(width: 1086, isAccessibilitySize: true), .wrapping)
  }

  func testFocusFitsEverySizeBeforeAndWhilePicking() async throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    for state in ["idle", "picking"] {
      let store = TalkStore(
        settings: ConversationSettings(answeringStyle: .vocalisSpeaks, talkView: .focus),
        dependencies: TalkDependencies(
          rephraser: FixedTalkRephraser(rewrites: ["Could I have some water later, please?"]),
          tts: SilentTTS()))
      if state == "picking" {
        store.draft = "water later"
        store.showOtherWays()
        await store.settle()
        XCTAssertEqual(store.moment, .pick)
      }
      for size in sizes {
        let host = UIHostingController(
          rootView: TalkScreen(store: store, strings: TalkStrings(localeIdentifier: "en")))
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = host
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(300))
        window.layoutIfNeeded()
        let name = "focus-\(state)-\(Int(size.width))x\(Int(size.height))"
        XCTAssertLessThanOrEqual(host.sizeThatFits(in: size).width, size.width + 0.5, name)
        attach(host.view, name: name)
        window.isHidden = true
        window.rootViewController = nil
      }
    }
  }

  private func attach(_ view: UIView, name: String) {
    let image = UIGraphicsImageRenderer(bounds: view.bounds).image { _ in
      view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
    }
    let attachment = XCTAttachment(image: image)
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}

private actor SilentTTS: TTSService {
  nonisolated var origin: ServiceOrigin { .fake }
  var speakingState: TTSSpeakingState { .idle }
  func speak(_ utterance: TTSUtterance) async throws(TTSError) {}
  func stop() async {}
  func replay() async throws(TTSError) {}
}
