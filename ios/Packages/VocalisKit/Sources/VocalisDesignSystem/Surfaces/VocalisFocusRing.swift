import SwiftUI

extension View {
  /// A 3 pt ring in `focusRing`, 2 pt outside a focused control (section 9.3).
  public func vocalisFocusRing(in shape: some InsettableShape = Capsule()) -> some View {
    modifier(VocalisFocusRingModifier(shape: shape))
  }
}

private struct VocalisFocusRingModifier<S: InsettableShape>: ViewModifier {
  @FocusState private var isFocused: Bool

  let shape: S

  private let width: CGFloat = 3
  private let gap: CGFloat = 2

  func body(content: Content) -> some View {
    content
      .focused($isFocused)
      .overlay {
        if isFocused {
          shape
            .inset(by: -(gap + width))
            .strokeBorder(VocalisColor.focusRing.color, lineWidth: width)
            .allowsHitTesting(false)
        }
      }
  }
}
