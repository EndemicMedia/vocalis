import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Top-level navigation of the app (`06-ux-accessibility.md`, section 2).
///
/// - Regular width (iPad full screen, wide Stage Manager windows): a sidebar
///   that lists every destination and stays visible, so all five destinations
///   are reachable with one tap at every Dynamic Type size. A top tab bar
///   would page its items ("Next Page") when titles are long or text is
///   large, which hides destinations.
/// - Compact width (narrow Stage Manager or Split View windows): a bottom tab
///   bar.
///
/// Both layouts show one item per destination of the shell view model and
/// keep the selection in sync with ``ShellViewModel/selectedDestination``.
/// Selecting goes through ``ShellViewModel/select(_:)``, so the shell decides
/// which destinations are valid. The view knows no concrete service or view
/// model type.
///
/// Identifiers (documented in ``ShellAccessibilityID``):
/// - Each tab or sidebar item: `tab-<destination>`.
/// - Each root screen: `screen-<destination>`, set by this view on the
///   container of the destination content.
///
/// Titles and hints come from ``ShellStrings``. Items are at least 44 pt tall
/// and wrap at large Dynamic Type sizes instead of truncating.
public struct ShellNavigationView<Content: View>: View {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  @ScaledMetric(relativeTo: .body) private var idealSidebarWidth = VocalisSidebarWidth.ideal

  private let shell: any ShellViewModel
  private let strings: ShellStrings
  private let content: (AppDestination) -> Content

  /// Destination shown by the layouts. Mirrors ``ShellViewModel`` so the view
  /// also updates for conformers that are not observable; observable ones
  /// update it through `onChange`.
  @State private var current: AppDestination

  /// Creates the navigation.
  ///
  /// - Parameters:
  ///   - shell: Navigation state of the shell.
  ///   - strings: String source. Defaults to the system language.
  ///   - content: Root view of a destination. It is wrapped in a container
  ///     that carries the `screen-<destination>` identifier and the screen
  ///     title.
  public init(
    shell: any ShellViewModel,
    strings: ShellStrings = .current,
    @ViewBuilder content: @escaping (AppDestination) -> Content
  ) {
    self.shell = shell
    self.strings = strings
    self.content = content
    _current = State(initialValue: shell.selectedDestination)
  }

  public var body: some View {
    Group {
      if horizontalSizeClass == .compact {
        tabLayout
      } else {
        sidebarLayout
      }
    }
    .onChange(of: shell.selectedDestination) { _, destination in
      current = destination
    }
  }

  private var tabLayout: some View {
    TabView(selection: selection) {
      ForEach(items) { item in
        Tab(value: item.destination) {
          ShellScreenContainer(item: item) {
            content(item.destination)
          }
        } label: {
          Label(item.title, systemImage: item.systemImage)
        }
        .accessibilityLabel(Text(verbatim: item.title))
        .accessibilityHint(Text(verbatim: item.hint))
        .accessibilityIdentifier(item.tabIdentifier)
      }
    }
  }

  private var sidebarLayout: some View {
    NavigationSplitView(columnVisibility: .constant(.all)) {
      List(items, selection: optionalSelection) { item in
        Label {
          Text(verbatim: item.title)
            .vocalisFont(.bodyEmphasized)
            .vocalisForeground(.textPrimary)
        } icon: {
          Image(systemName: item.systemImage)
            .vocalisForeground(.primary)
        }
        .vocalisTouchTarget()
        .tag(item.destination)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: item.title))
        .accessibilityHint(Text(verbatim: item.hint))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(item.tabIdentifier)
      }
      .navigationSplitViewColumnWidth(
        min: VocalisSidebarWidth.minimum,
        ideal: min(idealSidebarWidth, VocalisSidebarWidth.maximum),
        max: VocalisSidebarWidth.maximum
      )
      .navigationTitle(Text(verbatim: navigationLabel))
      .accessibilityLabel(Text(verbatim: navigationLabel))
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
    } detail: {
      ShellScreenContainer(item: selectedItem) {
        content(current)
      }
      .id(current)
    }
    .navigationSplitViewStyle(.balanced)
  }

  private var items: [ShellNavigationItem] {
    ShellNavigationItem.items(for: shell.destinations, strings: strings)
  }

  private var selectedItem: ShellNavigationItem {
    ShellNavigationItem(destination: current, strings: strings)
  }

  private var navigationLabel: String {
    strings.string(ShellStringKey.navigationLabel)
  }

  private var selection: Binding<AppDestination> {
    Binding(
      get: { current },
      set: { select($0) }
    )
  }

  private var optionalSelection: Binding<AppDestination?> {
    Binding(
      get: { current },
      set: { destination in
        if let destination {
          select(destination)
        }
      }
    )
  }

  private func select(_ destination: AppDestination) {
    shell.select(destination)
    current = shell.selectedDestination
  }
}

/// Container of a destination's root screen: navigation title and the stable
/// `screen-<destination>` identifier.
struct ShellScreenContainer<Content: View>: View {
  let item: ShellNavigationItem
  @ViewBuilder let content: Content

  var body: some View {
    NavigationStack {
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .vocalisBackground(.background)
        .navigationTitle(Text(verbatim: item.screenTitle))
        #if os(iOS)
          .navigationBarTitleDisplayMode(.large)
        #endif
    }
    // A container keeps the identifier on the screen while children keep
    // their own identifiers.
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(item.screenIdentifier)
  }
}

#if DEBUG
  /// Stand-in shell for previews. Production uses the app's shell model.
  @MainActor
  @Observable
  private final class PreviewShell: ShellViewModel {
    var selectedDestination: AppDestination = .home
    let statusPresenter: any StatusPresenter = PreviewStatusPresenter()
  }

  @MainActor
  private final class PreviewStatusPresenter: StatusPresenter {
    var currentMessage: StatusMessage?
    var canRetry: Bool { false }
    func present(_ message: StatusMessage, retry: StatusRetryAction?) {}
    func dismiss() {}
    func retry() {}
  }

  private struct PreviewScreen: View {
    let destination: AppDestination

    var body: some View {
      Text(verbatim: ShellStrings.current.placeholderBody(for: destination))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .vocalisPadding(VocalisSpacing.l)
    }
  }

  #Preview("Navigation") {
    ShellNavigationView(shell: PreviewShell()) { PreviewScreen(destination: $0) }
  }

  #Preview("Navigation, Portuguese") {
    ShellNavigationView(shell: PreviewShell(), strings: ShellStrings(localeIdentifier: "pt-BR")) {
      PreviewScreen(destination: $0)
    }
  }

  #Preview("Navigation, Accessibility 5, dark") {
    ShellNavigationView(shell: PreviewShell()) { PreviewScreen(destination: $0) }
      .dynamicTypeSize(.accessibility5)
      .preferredColorScheme(.dark)
  }
#endif
