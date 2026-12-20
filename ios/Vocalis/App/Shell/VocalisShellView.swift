import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Root of the app shell: the adaptive navigation container (V1-T03).
///
/// The layout follows the horizontal size class through ``ShellLayout``:
/// - Regular width (full screen in portrait or landscape, large Stage Manager
///   windows): a `NavigationSplitView` with a persistent sidebar beside the
///   destination, so every destination stays visible and one tap away.
/// - Compact width (narrow Stage Manager windows, Split View, Slide Over): a
///   `TabView` with a bottom tab bar that shows every destination.
///
/// Neither destination views nor any file outside this one branch on size
/// class. Rotation keeps the layout; a window resize that crosses the size
/// class boundary swaps the container and keeps the selected destination.
///
/// Selection is state-driven: both containers bind to
/// ``ShellViewModel/selectedDestination`` and write through
/// ``ShellViewModel/select(_:)``, so tests and feature views switch
/// destinations through the shell model alone.
///
/// Destination views and the status banner plug in through the `destination`
/// and `statusBanner` builders, which the composition root in `ContentView`
/// supplies; this view does not change when they do. Each destination gets its
/// own `NavigationStack`, so destination views set their title and push
/// screens but never create a stack. The status banner shows above the
/// container on every destination while ``StatusPresenter/currentMessage`` is
/// set.
struct VocalisShellView<Destination: View, StatusBanner: View>: View {
  private let shell: any ShellViewModel
  private let strings: ShellStrings
  private let destination: (AppDestination) -> Destination
  private let statusBanner: (any StatusPresenter) -> StatusBanner

  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @State private var columnVisibility: NavigationSplitViewVisibility = .all
  /// Fixed icon column, so every sidebar title starts at the same edge and
  /// wide symbols never spill outside the row. Scales with Dynamic Type.
  @ScaledMetric(relativeTo: .body) private var sidebarIconWidth = VocalisSpacing.xl

  /// Creates the shell.
  ///
  /// - Parameters:
  ///   - shell: Selection and status state.
  ///   - strings: Tab titles and hints. Defaults to the user's language.
  ///   - destination: Root view of a destination.
  ///   - statusBanner: Banner for the presenter's current message. Called only
  ///     while a message is shown.
  init(
    shell: any ShellViewModel,
    strings: ShellStrings = .current,
    @ViewBuilder destination: @escaping (AppDestination) -> Destination,
    @ViewBuilder statusBanner: @escaping (any StatusPresenter) -> StatusBanner
  ) {
    self.shell = shell
    self.strings = strings
    self.destination = destination
    self.statusBanner = statusBanner
  }

  var body: some View {
    // A stack, not a safe area inset, so the container lays out again below
    // the banner like it does on a window resize.
    VStack(spacing: 0) {
      if shell.statusPresenter.currentMessage != nil {
        statusBanner(shell.statusPresenter)
      }
      container
    }
  }

  @ViewBuilder
  private var container: some View {
    switch ShellLayout(horizontalSizeClass: horizontalSizeClass) {
    case .sidebar:
      sidebarLayout
    case .tabs:
      tabLayout
    }
  }

  private var sidebarLayout: some View {
    NavigationSplitView(columnVisibility: $columnVisibility) {
      List {
        ForEach(shell.destinations) { item in
          sidebarRow(item)
        }
      }
      .listStyle(.plain)
      .scrollContentBackground(.hidden)
      .vocalisBackground(.surface)
      .navigationTitle(ShellBrand.appName)
    } detail: {
      NavigationStack {
        destination(shell.selectedDestination)
      }
      // A new destination starts with an empty navigation path.
      .id(shell.selectedDestination)
    }
    .navigationSplitViewStyle(.balanced)
  }

  /// One sidebar row. The shell draws the selection with design tokens rather
  /// than the system sidebar highlight, which paints the app accent at about
  /// 4.3:1 on its gray fill: the selected row is a `primary` fill with
  /// `onPrimary` text, the others `textPrimary` on `surface`, both audited
  /// text pairs. The row also carries the Selected trait, so the state never
  /// depends on color alone. The label, padding included, is the tap area.
  private func sidebarRow(_ item: AppDestination) -> some View {
    let isSelected = shell.isSelected(item)
    return Button {
      shell.select(item)
    } label: {
      HStack(spacing: VocalisSpacing.s) {
        Image(systemName: ShellDestinationSymbol.name(for: item))
          .frame(width: sidebarIconWidth)
          .accessibilityHidden(true)
        Text(strings.tabTitle(for: item))
      }
      .vocalisFont(.body)
      .vocalisForeground(isSelected ? .onPrimary : .textPrimary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.vertical, VocalisSpacing.s)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .frame(minHeight: VocalisTouchTarget.minimum)
    .listRowBackground(isSelected ? VocalisColor.primary.color : VocalisColor.surface.color)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier(ShellAccessibilityID.tab(item))
    .accessibilityHint(strings.tabHint(for: item))
  }

  private var tabLayout: some View {
    TabView(selection: selection) {
      ForEach(shell.destinations) { item in
        Tab(value: item) {
          NavigationStack {
            destination(item)
          }
          .tint(Color.accentColor)
        } label: {
          itemLabel(item)
        }
        .accessibilityIdentifier(ShellAccessibilityID.tab(item))
        .accessibilityHint(strings.tabHint(for: item))
      }
    }
    // The selected tab sits on a gray fill where the app accent reaches only
    // about 4.3:1, so tab titles use the primary text color. The fill and the
    // Selected trait mark the current tab. Content keeps the app accent.
    .tint(VocalisColor.textPrimary.color)
  }

  /// Tab bar item of a destination. The symbol is decorative: the title is
  /// the accessibility label.
  private func itemLabel(_ item: AppDestination) -> some View {
    Label {
      Text(strings.tabTitle(for: item))
        .vocalisForeground(.textPrimary)
    } icon: {
      Image(systemName: ShellDestinationSymbol.name(for: item))
        .accessibilityHidden(true)
    }
  }

  private var selection: Binding<AppDestination> {
    Binding(
      get: { shell.selectedDestination },
      set: { shell.select($0) }
    )
  }
}

/// Navigation container the shell uses for a horizontal size class.
enum ShellLayout: Equatable {
  /// Persistent sidebar beside the destination.
  case sidebar

  /// Bottom tab bar.
  case tabs

  /// Compact width gets tabs. Regular width, and an unknown size class, get
  /// the sidebar: iPad windows are regular unless narrowed.
  init(horizontalSizeClass: UserInterfaceSizeClass?) {
    switch horizontalSizeClass {
    case .compact:
      self = .tabs
    case .regular, nil:
      self = .sidebar
    @unknown default:
      self = .sidebar
    }
  }
}
