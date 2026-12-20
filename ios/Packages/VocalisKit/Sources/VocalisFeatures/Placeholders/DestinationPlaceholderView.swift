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
/// Layout follows the design tokens only: ``VocalisSpacing`` for gaps,
/// ``VocalisContentWidth`` (scaled with Dynamic Type) for the text column,
/// ``VocalisTypography`` for text and the symbol, and audited color pairs
/// (`textPrimary`/`textSecondary` on `background`). Text wraps at every
/// Dynamic Type size and the content scrolls in short or narrow windows
/// (portrait, landscape, Stage Manager). Text is left-aligned.
///
/// The navigation title is one line and truncates in a narrow window or at
/// accessibility sizes, so then the content repeats it as a wrapping heading
/// (``PlaceholderLayout/showsContentHeading(horizontalSizeClass:dynamicTypeSize:)``).
/// That repeat is hidden from VoiceOver, which reads the navigation title.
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
  private let content: PlaceholderContent
  private let screenIdentifier: String?
  private let accessory: Accessory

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
      PlaceholderColumn(content: content) { accessory }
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

/// Text column of a placeholder: symbol, optional wrapping heading, body,
/// "coming soon" line and accessory. A separate view from the scroll view so
/// off-screen rendering in tests can draw it (`ImageRenderer` does not draw
/// `ScrollView` content).
struct PlaceholderColumn<Accessory: View>: View {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @ScaledMetric(relativeTo: .body) private var readableWidth = VocalisContentWidth.readable

  let content: PlaceholderContent
  let accessory: Accessory

  init(content: PlaceholderContent, @ViewBuilder accessory: () -> Accessory) {
    self.content = content
    self.accessory = accessory()
  }

  private var showsContentHeading: Bool {
    PlaceholderLayout.showsContentHeading(
      horizontalSizeClass: horizontalSizeClass, dynamicTypeSize: dynamicTypeSize)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Image(systemName: content.systemImage)
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textSecondary)
        .accessibilityHidden(true)

      if showsContentHeading {
        Text(verbatim: content.title)
          .vocalisFont(.title)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityHidden(true)
      }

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
    .frame(maxWidth: readableWidth, alignment: .leading)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
  }
}
