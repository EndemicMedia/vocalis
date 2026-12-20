#if canImport(UIKit)
  import SwiftUI
  import Testing
  import UIKit
  import VocalisContracts
  import VocalisDesignSystem
  import VocalisFeatures

  /// Hosted layout checks. They run on the iOS Simulator only; macOS
  /// `swift test` skips this file.
  @MainActor
  @Suite("StatusBanner hosted layout")
  struct StatusBannerHostedLayoutTests {
    static let compactWindow = CGSize(width: 375, height: 600)

    private func banner(
      severity: StatusSeverity, canRetry: Bool, size: DynamicTypeSize
    ) -> some View {
      StatusBanner(
        content: StatusBannerContent(
          message: StatusMessage(
            severity: severity, messageKey: ShellStringKey.genericMessage(severity)),
          canRetry: canRetry,
          strings: ShellStrings(localeIdentifier: "en")),
        onDismiss: {}, onRetry: {}
      )
      .dynamicTypeSize(size)
    }

    private func measuredSize(_ view: some View, height: CGFloat = .infinity) -> CGSize {
      let host = UIHostingController(rootView: view)
      let window = UIWindow(frame: CGRect(origin: .zero, size: Self.compactWindow))
      window.rootViewController = host
      window.makeKeyAndVisible()
      return host.sizeThatFits(in: CGSize(width: Self.compactWindow.width, height: height))
    }

    @Test(arguments: StatusSeverity.allCases)
    func accessibility5BannerFitsCompactWindow(severity: StatusSeverity) {
      let size = measuredSize(banner(severity: severity, canRetry: true, size: .accessibility5))
      print("V1-T08 AX5 375x600 \(severity.rawValue) retry: \(size.width) x \(size.height)")
      #expect(size.width <= Self.compactWindow.width)
      #expect(size.height <= Self.compactWindow.height)
    }

    @Test(arguments: ["en", "pt-BR"])
    func accessibility5BannerNeverExceedsOfferedHeight(locale: String) {
      let view = StatusBanner(
        content: StatusBannerContent(
          message: StatusMessage(
            severity: .error, messageKey: ShellStringKey.genericMessage(.error)),
          canRetry: true,
          strings: ShellStrings(localeIdentifier: locale)),
        onDismiss: {}, onRetry: {}
      )
      .dynamicTypeSize(.accessibility5)
      for height in [Self.compactWindow.height, 400, 300] {
        let size = measuredSize(view, height: height)
        print("V1-T08 AX5 \(locale) offered \(height): \(size.width) x \(size.height)")
        #expect(size.height <= height)
      }
    }

    @Test func accessibility5ActionsStackBelowMessage() {
      let withRetry = measuredSize(banner(severity: .error, canRetry: true, size: .accessibility5))
      let withoutRetry = measuredSize(
        banner(severity: .error, canRetry: false, size: .accessibility5))
      // Retry adds a full extra row (at least the 44 pt touch target) when stacked.
      #expect(withRetry.height - withoutRetry.height >= VocalisTouchTarget.minimum)
    }

    @Test func largeTextBannerIsShorterThanAccessibility5() {
      let normal = measuredSize(banner(severity: .error, canRetry: true, size: .large))
      let ax5 = measuredSize(banner(severity: .error, canRetry: true, size: .accessibility5))
      #expect(normal.height < ax5.height)
    }
  }
#endif
