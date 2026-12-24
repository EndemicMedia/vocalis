import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The one canvas of the app (`20-ui-specification.md`, sections 4 and 5).
///
/// The place on screen, a floating labelled switcher for the four places, and
/// Urgent, which is named in every look and never one of the places.
/// ``CanvasMetrics`` picks the look from the window and the text size:
///
/// | Layout | Switcher | Urgent |
/// |---|---|---|
/// | Wide, medium | Rail on the leading edge | Under the rail |
/// | Compact | Capsule along the bottom | Top trailing corner |
/// | Large text, tall | Two by two at the bottom | Top corner, or above the switcher if short |
/// | Large text, short landscape | Column on the leading edge | Top trailing corner |
///
/// The hosted screens are pluggable: the canvas knows only the `content`,
/// `statusBanner` and `urgentBoard` builders. Each place gets its own
/// `NavigationStack`, so screens set their title and push but never create a
/// stack. The content keeps its identity when the window is resized, rotated
/// or the text size changes; only the switcher moves.
///
/// Identifiers: `tab-<destination>` on the switcher items,
/// `urgent-button` on Urgent; screens set `screen-<destination>`.
public struct VocalisCanvas<Content: View, Banner: View, Urgent: View>: View {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @ScaledMetric(relativeTo: .body) private var bodyLineHeight = 22.0

  private let shell: any ShellViewModel
  private let strings: CanvasStrings
  private let conversationRunning: Bool
  private let listening: ListeningNotice?
  private let content: (AppDestination) -> Content
  private let statusBanner: (any StatusPresenter) -> Banner
  private let urgentBoard: (@escaping @MainActor () -> Void) -> Urgent

  @State private var selection: ShellSelection
  @State private var isUrgentOpen = false

  /// - Parameters:
  ///   - shell: Selection and status state.
  ///   - strings: Switcher strings. Defaults to the system language.
  ///   - conversationRunning: Marks Talk while the user is elsewhere.
  ///   - listening: While the microphone is on, shown on every other place and
  ///     over Urgent.
  ///   - content: Root view of a place.
  ///   - statusBanner: Banner of the presenter's current message. Built only
  ///     while a message is shown.
  ///   - urgentBoard: The Urgent stage. It receives the action that closes it.
  public init(
    shell: any ShellViewModel,
    strings: CanvasStrings = CanvasStrings(),
    conversationRunning: Bool = false,
    listening: ListeningNotice? = nil,
    @ViewBuilder content: @escaping (AppDestination) -> Content,
    @ViewBuilder statusBanner: @escaping (any StatusPresenter) -> Banner,
    @ViewBuilder urgentBoard: @escaping (@escaping @MainActor () -> Void) -> Urgent
  ) {
    self.shell = shell
    self.strings = strings
    self.conversationRunning = conversationRunning
    self.listening = listening
    self.content = content
    self.statusBanner = statusBanner
    self.urgentBoard = urgentBoard
    _selection = State(initialValue: ShellSelection(shell: shell))
  }

  public var body: some View {
    GeometryReader { proxy in
      let metrics = metrics(for: proxy)
      ZStack {
        canvas(metrics, height: proxy.size.height)
          // Under a stage the canvas takes no touch, focus or VoiceOver.
          .disabled(isUrgentOpen)
          .accessibilityHidden(isUrgentOpen)
        if isUrgentOpen {
          urgentBoard { isUrgentOpen = false }
            .accessibilityAddTraits(.isModal)
            .safeAreaInset(edge: .top) {
              if let listening {
                ListeningCapsule(notice: listening)
              }
            }
        }
      }
    }
    .vocalisBackground(.background)
    .vocalisSystemAccessibility()
    .focusedSceneValue(
      \.vocalisCanvasActions,
      CanvasActions(
        select: { destination in
          // The places are not reachable under a stage (section 4.6).
          guard !isUrgentOpen else { return }
          selection.select(destination, in: shell)
        },
        openUrgent: { isUrgentOpen = true })
    )
    .onChange(of: shell.selectedDestination) {
      selection.sync(with: shell)
    }
    .onChange(of: ObjectIdentifier(shell)) {
      selection.sync(with: shell)
    }
  }

  private func metrics(for proxy: GeometryProxy) -> CanvasMetrics {
    // The keyboard is added back, so typing never changes the layout.
    CanvasMetrics(
      width: Double(proxy.size.width),
      height: Double(proxy.size.height + proxy.safeAreaInsets.bottom),
      isCompactWidth: horizontalSizeClass == .compact,
      isAccessibilitySize: dynamicTypeSize.isAccessibilitySize,
      bodyLineHeight: bodyLineHeight
    )
  }

  private func canvas(_ metrics: CanvasMetrics, height: CGFloat) -> some View {
    let style = Self.style(for: metrics.layout)
    let isLeading = style == .rail || style == .side
    // In a short window a row for Urgent above the two-by-two switcher would
    // leave the place no room, so Urgent leads the switcher's own space.
    let urgentWithSwitcher = style == .rail || (style == .grid && metrics.isShort)
    // Each `if` keeps its slot, so the content keeps its identity when the
    // switcher moves.
    return VStack(spacing: 0) {
      if shell.statusPresenter.currentMessage != nil {
        statusBanner(shell.statusPresenter)
      }
      HStack(spacing: 0) {
        if isLeading {
          leadingSwitcher(style, withUrgent: urgentWithSwitcher)
        }
        VStack(spacing: 0) {
          if !urgentWithSwitcher {
            urgentRow
          }
          // Talk has its own status.
          if let listening, selection.current != .communicate {
            ListeningCapsule(notice: listening) { selection.select(.communicate, in: shell) }
              .vocalisPadding(VocalisSpacing.xs)
          }
          NavigationStack {
            content(selection.current)
          }
          // A new place starts with an empty navigation path.
          .id(selection.current)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          if !isLeading {
            bottomSwitcher(
              style,
              withUrgent: urgentWithSwitcher,
              maxHeight: CGFloat(
                CanvasMetrics.bottomSwitcherMaximumHeight(height: Double(height))))
          }
        }
      }
    }
  }

  static func style(for layout: CanvasLayout) -> SwitcherStyle {
    switch layout {
    case .wide, .medium: .rail
    case .compact: .capsule
    // One compact row: a grid would fill the screen and leave no room for the conversation.
    case .largeTall: .capsule
    case .largeShort: .side
    }
  }

  private func switcher(_ style: SwitcherStyle, withUrgent: Bool) -> some View {
    PlaceSwitcher(
      items: PlaceItem.standard(strings: strings),
      selection: selection.current,
      style: style,
      conversationRunning: conversationRunning,
      strings: strings,
      onSelect: { selection.select($0, in: shell) },
      onUrgent: withUrgent ? { isUrgentOpen = true } : nil
    )
  }

  /// The switcher, scrolling when the window is lower than it, so no place is
  /// ever clipped.
  private func scrollingWhenNeeded(_ style: SwitcherStyle, withUrgent: Bool) -> some View {
    ViewThatFits(in: .vertical) {
      switcher(style, withUrgent: withUrgent)
      ScrollView {
        switcher(style, withUrgent: withUrgent)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
  }

  private func leadingSwitcher(_ style: SwitcherStyle, withUrgent: Bool) -> some View {
    scrollingWhenNeeded(style, withUrgent: withUrgent)
      .hiddenWhileUrgentIsOpen(isUrgentOpen)
      .fixedSize(horizontal: true, vertical: false)
      .frame(maxHeight: .infinity)
      .vocalisPadding(VocalisSpacing.m)
  }

  private func bottomSwitcher(
    _ style: SwitcherStyle, withUrgent: Bool, maxHeight: CGFloat
  ) -> some View {
    HeightCap(maxHeight: maxHeight) {
      scrollingWhenNeeded(style, withUrgent: withUrgent)
        .hiddenWhileUrgentIsOpen(isUrgentOpen)
    }
    .vocalisPadding(VocalisSpacing.xs)
  }

  private var urgentRow: some View {
    HStack {
      Spacer(minLength: 0)
      UrgentButton(strings: strings) { isUrgentOpen = true }
    }
    .padding(.horizontal, VocalisSpacing.m)
    .padding(.top, VocalisSpacing.xs)
    .hiddenWhileUrgentIsOpen(isUrgentOpen)
  }
}

extension View {
  /// Under the Urgent board the places must not be reachable by anyone, including assistive
  /// technology. `hidden()` removes the view from the accessibility tree and keeps its space,
  /// so nothing moves when the board closes.
  @ViewBuilder
  fileprivate func hiddenWhileUrgentIsOpen(_ isOpen: Bool) -> some View {
    if isOpen { hidden() } else { self }
  }
}

extension VocalisCanvas where Banner == EmptyView, Urgent == UrgentUnavailableBoard {
  /// A canvas with no status banner and an Urgent board without services.
  public init(
    shell: any ShellViewModel,
    strings: CanvasStrings = CanvasStrings(),
    @ViewBuilder content: @escaping (AppDestination) -> Content
  ) {
    self.init(
      shell: shell, strings: strings, content: content,
      statusBanner: { _ in EmptyView() },
      urgentBoard: { UrgentUnavailableBoard(onClose: $0) })
  }
}

/// Gives its child the height it asks for, up to `maxHeight`.
private struct HeightCap: Layout {
  let maxHeight: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    guard let child = subviews.first else { return .zero }
    let ideal = child.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    return CGSize(width: proposal.width ?? ideal.width, height: min(ideal.height, maxHeight))
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    subviews.first?.place(
      at: CGPoint(x: bounds.midX, y: bounds.midY),
      anchor: .center,
      proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
  }
}
