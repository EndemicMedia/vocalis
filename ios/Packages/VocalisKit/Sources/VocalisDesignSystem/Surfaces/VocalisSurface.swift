import SwiftUI

/// The layer a surface belongs to (`20-ui-specification.md`, section 3.1).
public enum SurfaceKind: Sendable, CaseIterable {
  /// Place switcher, conversation controls, dock and capsules. The only glass.
  case control
  /// A panel or the Urgent board. Solid.
  case panel
  /// A card with words. Solid.
  case card
  /// A card with a soft accent fill. Solid.
  case soft
  /// A stage: the flat background. Solid.
  case stage
}

/// How a surface is drawn, chosen from its kind and the settings.
public enum SurfaceTreatment: Sendable, Equatable {
  /// Opaque fill.
  case solid
  /// Opaque fill with a 2 pt `border` outline and no shadow.
  case solidOutlined
  /// Liquid Glass on iPadOS 26, material on iPadOS 18.
  case translucent

  public static func resolve(
    kind: SurfaceKind, settings: VocalisAccessibilitySettings
  ) -> SurfaceTreatment {
    if settings.increaseContrast { return .solidOutlined }
    if kind == .control {
      return settings.reduceTransparency ? .solidOutlined : .translucent
    }
    return .solid
  }
}

extension EnvironmentValues {
  /// True inside a control surface, where a button is never a second glass.
  @Entry public var vocalisOnControlSurface: Bool = false
}

extension View {
  /// The only place that names glass or a material. Picks by OS and settings.
  public func vocalisSurface(
    _ kind: SurfaceKind,
    in shape: some InsettableShape = Capsule(),
    interactive: Bool = false
  ) -> some View {
    modifier(VocalisSurfaceModifier(kind: kind, shape: shape, interactive: interactive))
  }

  /// `matchedGeometryEffect` on every OS, plus `glassEffectID` on iPadOS 26.
  @ViewBuilder
  public func vocalisMorph(
    _ id: some Hashable & Sendable,
    in namespace: Namespace.ID,
    isSource: Bool = true
  ) -> some View {
    if #available(iOS 26.0, macOS 26.0, *) {
      glassEffectID(id, in: namespace)
        .matchedGeometryEffect(id: id, in: namespace, isSource: isSource)
    } else {
      matchedGeometryEffect(id: id, in: namespace, isSource: isSource)
    }
  }
}

/// `GlassEffectContainer` on iPadOS 26, a plain `Group` on 18.
public struct VocalisGlassGroup<Content: View>: View {
  private let content: Content

  public init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  public var body: some View {
    if #available(iOS 26.0, macOS 26.0, *) {
      GlassEffectContainer { content }
    } else {
      Group { content }
    }
  }
}

private struct VocalisSurfaceModifier<S: InsettableShape>: ViewModifier {
  @Environment(\.vocalisAccessibility) private var accessibility
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.dynamicTypeSize) private var typeSize

  let kind: SurfaceKind
  let shape: S
  let interactive: Bool

  func body(content: Content) -> some View {
    switch treatment {
    case .solid:
      solid(content, outlined: false)
    case .solidOutlined:
      solid(content, outlined: true)
    case .translucent:
      translucent(content.environment(\.vocalisOnControlSurface, true))
    }
  }

  /// At accessibility text sizes a control grows over the content scrolling under it, and text on
  /// glass over changing content has no contrast that can be relied on: it is drawn solid.
  private var treatment: SurfaceTreatment {
    let resolved = SurfaceTreatment.resolve(kind: kind, settings: accessibility)
    return resolved == .translucent && typeSize.isAccessibilitySize ? .solid : resolved
  }

  private var fill: VocalisColor {
    switch kind {
    case .control, .panel, .card: .surface
    case .soft: .accentSoft
    case .stage: .background
    }
  }

  private func solid(_ content: Content, outlined: Bool) -> some View {
    content
      .environment(\.vocalisOnControlSurface, kind == .control)
      .background {
        shape
          .fill(fill.color)
          .shadow(
            color: Self.shadow.opacity(outlined ? 0 : shadowOpacity),
            radius: kind == .panel ? 16 : 4,
            y: kind == .panel ? 12 : 1)
      }
      .overlay {
        if outlined {
          shape
            .strokeBorder(VocalisColor.border.color, lineWidth: VocalisBorderWidth.strong)
            .allowsHitTesting(false)
        }
      }
  }

  @ViewBuilder
  private func translucent(_ content: some View) -> some View {
    if #available(iOS 26.0, macOS 26.0, *) {
      content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
    } else {
      content
        .background {
          shape
            .fill(VocalisColor.surface.color.opacity(0.55))
            .background(.regularMaterial, in: shape)
            .shadow(color: Self.shadow.opacity(0.13), radius: 16, y: 12)
        }
        .overlay {
          shape
            .strokeBorder(
              Color.white.opacity(colorScheme == .dark ? 0.16 : 0.9),
              lineWidth: VocalisBorderWidth.standard
            )
            .allowsHitTesting(false)
        }
    }
  }

  /// A dark blue. Content has no visible shadow in dark mode.
  private static var shadow: Color { Color(SRGBColor(hex: 0x182440)) }

  private var shadowOpacity: Double {
    if colorScheme == .dark { return 0 }
    switch kind {
    case .panel: return 0.13
    case .card, .soft: return 0.05
    case .control, .stage: return 0
    }
  }
}
