import SwiftUI

/// A button in one of the looks of section 10.3, on the system's own styles.
///
/// A button on a control surface stays a plain or filled system button, never a
/// second glass (section 3.1).
public struct VocalisButton<Label: View>: View {
  public enum Kind: Sendable, CaseIterable {
    case filled, plain, outline, text, onControl, stop
  }

  public enum Size: Sendable, CaseIterable {
    case small, regular, large

    /// Minimum height of the control.
    public var minimumHeight: CGFloat {
      switch self {
      case .small: VocalisTouchTarget.minimum
      case .regular: VocalisTouchTarget.primary
      case .large: VocalisTouchTarget.talk
      }
    }
  }

  private let kind: Kind
  private let size: Size
  private let isStopActive: Bool
  private let action: @MainActor () -> Void
  private let label: Label

  /// - Parameter isStopActive: for ``Kind/stop``, whether speech is running.
  ///   Stop is solid red while it is, and plain otherwise.
  public init(
    _ kind: Kind,
    size: Size = .regular,
    isStopActive: Bool = true,
    action: @escaping @MainActor () -> Void,
    @ViewBuilder label: () -> Label
  ) {
    self.kind = kind
    self.size = size
    self.isStopActive = isStopActive
    self.action = action
    self.label = label()
  }

  public var body: some View {
    styled
      .buttonBorderShape(.capsule)
      .vocalisFocusRing()
      #if os(iOS)
        .hoverEffect(.highlight)
      #endif
  }

  @ViewBuilder
  private var styled: some View {
    switch kind {
    case .filled:
      button(foreground: .onPrimary)
        .buttonStyle(.borderedProminent)
        .tint(VocalisColor.primary.color)
    case .plain:
      button(foreground: .textPrimary)
        .buttonStyle(.bordered)
        .tint(VocalisColor.secondary.color)
    case .outline:
      button(foreground: .textPrimary)
        .buttonStyle(.bordered)
        .tint(VocalisColor.secondary.color)
        .overlay {
          Capsule()
            .strokeBorder(VocalisColor.border.color, lineWidth: VocalisBorderWidth.standard)
            .allowsHitTesting(false)
        }
    case .text:
      button(foreground: .primary)
        .buttonStyle(.plain)
    case .onControl:
      button(foreground: .textPrimary)
        .buttonStyle(.bordered)
        .tint(VocalisColor.surface.color)
    case .stop:
      if isStopActive {
        button(foreground: .onUrgent)
          .buttonStyle(.borderedProminent)
          .tint(VocalisColor.statusError.color)
      } else {
        button(foreground: .textPrimary)
          .buttonStyle(.bordered)
          .tint(VocalisColor.secondary.color)
      }
    }
  }

  private func button(foreground: VocalisColor) -> some View {
    Button(action: action) {
      label
        .vocalisFont(.bodyEmphasized)
        .foregroundStyle(foreground.color)
        .frame(
          minWidth: VocalisTouchTarget.minimum,
          minHeight: size.minimumHeight
        )
        .contentShape(Rectangle())
    }
  }
}
