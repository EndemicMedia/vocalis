#if canImport(UIKit)
  import SwiftUI
  import Testing
  import UIKit
  import VocalisDesignSystem

  /// Hosted layout checks. They run on the iOS Simulator only; macOS
  /// `swift test` skips this file (V3-T04).
  ///
  /// `ImageRenderer` on macOS ignores the dynamicTypeSize environment, so the
  /// scaling of the type token the output card uses is measured here through
  /// a real UIKit host instead.
  @MainActor
  @Suite("OutputCard hosted layout")
  struct OutputCardHostedLayoutTests {
    private func measuredHeight(
      _ view: some View, width: CGFloat, size: DynamicTypeSize
    ) -> CGFloat {
      let host = UIHostingController(rootView: view.environment(\.dynamicTypeSize, size))
      let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 2000))
      window.rootViewController = host
      window.makeKeyAndVisible()
      return host.sizeThatFits(
        in: CGSize(width: width, height: .greatestFiniteMagnitude)
      ).height
    }

    @Test func communicationTextGrowsThroughAccessibilitySizes() {
      let text = String(
        repeating: "Olá! Eu preciso de ajuda para chegar ao banheiro, por favor. ", count: 4)
      let view = Text(verbatim: text)
        .font(VocalisTypography.communication.font)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 320, alignment: .leading)
      let normal = measuredHeight(view, width: 320, size: .large)
      let accessibility = measuredHeight(view, width: 320, size: .accessibility5)
      #expect(normal > 0)
      #expect(accessibility > normal)
    }
  }
#endif
