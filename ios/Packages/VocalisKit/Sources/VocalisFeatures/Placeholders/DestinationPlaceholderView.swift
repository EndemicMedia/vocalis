import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Shared layout of the placeholder screens.
///
/// Shows a decorative symbol, the description and the "coming in a future
/// version" line, so no destination is ever blank. It never creates a
/// `NavigationStack`: the shell owns the stack (``ShellNavigationView``) and
/// this view only sets the navigation title.
///
/// Layout follows the design tokens. Text wraps at every Dynamic Type size and
/// the content scrolls in short or narrow windows (portrait, landscape,
/// Stage Manager). Text is capped to a readable width and left-aligned.
///
/// Identifiers:
/// - `screen-<destination>`: set by ``ShellNavigationView`` on the screen
///   container. Pass `screenIdentifier` only when this view is hosted without
///   that container; otherwise the identifier would exist twice.
/// - `placeholder-<destination>-body`, `placeholder-coming-soon`: the two
///   text lines (``ShellAccessibilityID``).
///
/// `accessory` is extra content below the text, for a host that still needs
/// its own markers (the app shell keeps the V0 E2E-00 markers there).
public struct DestinationPlaceholderView<Accessory: View>: View {
  @ScaledMetric(relativeTo: .largeTitle) private var symbolSize = Self.symbolBaseSize

  private let content: PlaceholderContent
  private let screenIdentifier: String?
  private let accessory: Accessory

  /// Largest text column, so lines stay readable on a wide iPad.
  static var maxTextWidth: CGFloat { 640 }

  /// Symbol size at the default text size.
  static var symbolBaseSize: CGFloat { 56 }

  /// Creates the placeholder.
  ///
  /// - Parameters:
  ///   - content: What to show.
  ///   - screenIdentifier: Identifier for the whole screen. `nil` when the
  ///     host already sets `screen-<destination>`.
  ///   - accessory: Extra content below the text.
  public init(
    content: PlaceholderContent,
    screenIdentifier: String? = nil,
    @ViewBuilder accessory: () -> Accessory
  ) {
    self.content = content
    self.screenIdentifier = screenIdentifier
    self.accessory = accessory()
  }

  public var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        Image(systemName: content.systemImage)
          .font(.system(size: symbolSize))
          .vocalisForeground(.primary)
          .accessibilityHidden(true)

        Text(verbatim: content.body)
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier(content.bodyIdentifier)

        Text(verbatim: content.comingSoon)
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier(content.comingSoonIdentifier)

        accessory
      }
      .frame(maxWidth: Self.maxTextWidth, alignment: .leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisPadding(VocalisSpacing.l)
    }
    .vocalisBackground(.background)
    .navigationTitle(Text(verbatim: content.title))
    .modifier(ScreenIdentifier(identifier: screenIdentifier))
  }
}

extension DestinationPlaceholderView where Accessory == EmptyView {
  /// Creates the placeholder without extra content.
  public init(content: PlaceholderContent, screenIdentifier: String? = nil) {
    self.init(content: content, screenIdentifier: screenIdentifier) { EmptyView() }
  }
}

/// Adds a container identifier only when one is given.
private struct ScreenIdentifier: ViewModifier {
  let identifier: String?

  func body(content: Content) -> some View {
    if let identifier {
      content
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    } else {
      content
    }
  }
}
