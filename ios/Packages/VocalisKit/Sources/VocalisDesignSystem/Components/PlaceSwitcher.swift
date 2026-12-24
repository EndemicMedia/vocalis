import SwiftUI
import VocalisContracts

/// The four-item place switcher, with Urgent apart from the places.
///
/// Give ``onUrgent`` to draw Urgent with the switcher (under the rail, above
/// the other looks). A window that puts ``UrgentButton`` in a corner passes
/// `nil` and places it itself.
public struct PlaceSwitcher: View {
  @Environment(\.vocalisAccessibility) private var accessibility
  @Namespace private var namespace

  private let items: [PlaceItem]
  private let selection: AppDestination
  private let style: SwitcherStyle
  private let conversationRunning: Bool
  private let strings: CanvasStrings
  private let onSelect: @MainActor (AppDestination) -> Void
  private let onUrgent: (@MainActor () -> Void)?

  public init(
    items: [PlaceItem] = PlaceItem.standard(),
    selection: AppDestination,
    style: SwitcherStyle,
    conversationRunning: Bool = false,
    strings: CanvasStrings = CanvasStrings(),
    onSelect: @escaping @MainActor (AppDestination) -> Void,
    onUrgent: (@MainActor () -> Void)? = nil
  ) {
    self.items = items
    self.selection = selection
    self.style = style
    self.conversationRunning = conversationRunning
    self.strings = strings
    self.onSelect = onSelect
    self.onUrgent = onUrgent
  }

  public var body: some View {
    VStack(
      alignment: style == .rail ? .center : .trailing,
      spacing: VocalisSpacing.m - VocalisSpacing.xxs / 2
    ) {
      if style != .rail { urgent }
      VocalisGlassGroup {
        layout
          .vocalisPadding(VocalisSpacing.xs)
          .vocalisSurface(.control, in: containerShape)
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(strings.string(CanvasStringKey.placesLabel))
      if style == .rail { urgent }
    }
    // The bar along the bottom stays one small row at every text size; names are always shown.
    .dynamicTypeSize(
      style == .capsule ? ...DynamicTypeSize.xxxLarge : ...DynamicTypeSize.accessibility5
    )
    .vocalisAnimation(.morph, value: selection)
  }

  @ViewBuilder
  private var urgent: some View {
    if let onUrgent {
      UrgentButton(isCircle: style == .rail, strings: strings, action: onUrgent)
    }
  }

  private var containerShape: RoundedRectangle {
    // A radius of half the width or height makes the capsule of the rail and bar.
    RoundedRectangle(
      cornerRadius: style == .grid || style == .side ? VocalisRadius.panel : 46,
      style: .continuous)
  }

  @ViewBuilder
  private var layout: some View {
    switch style {
    case .rail, .side:
      VStack(spacing: VocalisSpacing.xs) {
        ForEach(items) { button($0) }
      }
      .frame(minWidth: VocalisTouchTarget.place)
      .fixedSize(horizontal: true, vertical: false)
    case .capsule:
      HStack(spacing: VocalisSpacing.xs) {
        ForEach(items) { button($0) }
      }
    case .grid:
      Grid(horizontalSpacing: VocalisSpacing.xs, verticalSpacing: VocalisSpacing.xs) {
        ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { start in
          GridRow {
            ForEach(items[start..<min(start + 2, items.count)]) { button($0) }
          }
        }
      }
    }
  }

  private func button(_ item: PlaceItem) -> some View {
    let isSelected = item.destination == selection
    let showsDot = conversationRunning && item.destination == .communicate && !isSelected
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.panel, style: .continuous)
    return Button {
      onSelect(item.destination)
    } label: {
      itemLabel(item, isSelected: isSelected)
        .frame(
          minWidth: style == .rail ? VocalisTouchTarget.place : VocalisTouchTarget.primary,
          maxWidth: style == .rail ? nil : .infinity,
          minHeight: style == .rail ? VocalisTouchTarget.place : VocalisTouchTarget.talk
        )
        .background { lens(for: item, isSelected: isSelected, shape: shape) }
        .overlay(alignment: .topTrailing) {
          if showsDot {
            Circle()
              .fill(VocalisColor.primary.color)
              .frame(width: VocalisSpacing.s, height: VocalisSpacing.s)
              .vocalisPadding(VocalisSpacing.xs)
              .accessibilityHidden(true)
          }
        }
        .contentShape(shape)
    }
    .buttonStyle(.plain)
    .vocalisFocusRing(in: shape)
    #if os(iOS)
      .hoverEffect(.highlight)
    #endif
    .accessibilityLabel(
      showsDot ? strings.conversationRunningLabel(item.title) : item.title
    )
    .accessibilityHint(strings.string(ShellStringKey.tabHint(item.destination)))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier(ShellAccessibilityID.tab(item.destination))
  }

  @ViewBuilder
  private func itemLabel(_ item: PlaceItem, isSelected: Bool) -> some View {
    let layout =
      style == .grid
      ? AnyLayout(HStackLayout(spacing: VocalisSpacing.xs))
      : AnyLayout(VStackLayout(spacing: VocalisSpacing.xxs))
    layout {
      Image(systemName: item.symbolName)
        .vocalisFont(.title)
        .accessibilityHidden(true)
      Text(item.title)
        .vocalisFont(.callout)
        .fontWeight(isSelected ? .bold : .regular)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .foregroundStyle((isSelected ? VocalisColor.primary : .textPrimary).color)
    .vocalisPadding(VocalisSpacing.xxs)
  }

  @ViewBuilder
  private func lens(
    for item: PlaceItem, isSelected: Bool, shape: RoundedRectangle
  ) -> some View {
    if isSelected {
      shape
        .fill(VocalisColor.surface.color)
        .overlay(
          shape.strokeBorder(VocalisColor.primary.color, lineWidth: VocalisBorderWidth.strong)
        )
        // Under Reduce Motion the lens jumps: each place gets its own id.
        .matchedGeometryEffect(
          id: accessibility.reduceMotion ? "place-lens-\(item.id.rawValue)" : "place-lens",
          in: namespace)
    }
  }
}

/// Urgent: always named, never one of the places.
public struct UrgentButton: View {
  @Environment(\.dynamicTypeSize) private var typeSize

  private let isCircle: Bool
  private let strings: CanvasStrings
  private let action: @MainActor () -> Void

  public init(
    isCircle: Bool = false,
    strings: CanvasStrings = CanvasStrings(),
    action: @escaping @MainActor () -> Void
  ) {
    self.isCircle = isCircle
    self.strings = strings
    self.action = action
  }

  public var body: some View {
    let shape = Capsule()
    // Side by side at large text: stacked, the button takes the room the place needs.
    let stack =
      typeSize.isAccessibilitySize && !isCircle
      ? AnyLayout(HStackLayout(spacing: VocalisSpacing.xs))
      : AnyLayout(VStackLayout(spacing: VocalisSpacing.xxs))
    Button(action: action) {
      stack {
        Image(systemName: "exclamationmark.triangle")
          .vocalisFont(.title)
          .accessibilityHidden(true)
        Text(strings.string(CanvasStringKey.urgent))
          .vocalisFont(.bodyEmphasized)
          .fixedSize()
      }
      .foregroundStyle(VocalisColor.statusError.color)
      .vocalisPadding(VocalisSpacing.xs)
      .frame(
        minWidth: isCircle ? VocalisTouchTarget.urgent : VocalisTouchTarget.place - 12,
        minHeight: isCircle ? VocalisTouchTarget.urgent : VocalisTouchTarget.primary
      )
      .contentShape(shape)
    }
    .buttonStyle(.plain)
    .vocalisSurface(.control, in: shape, interactive: true)
    .vocalisFocusRing(in: shape)
    .accessibilityIdentifier(CanvasAccessibilityID.urgent)
  }
}
