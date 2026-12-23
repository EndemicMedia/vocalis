import SwiftUI

/// Soft, still colour behind everything. Flat under Increase Contrast and
/// Reduce Transparency; never changes colour under Reduce Motion.
public struct Atmosphere: View {
  @Environment(\.vocalisAccessibility) private var accessibility

  private let tone: AtmosphereTone

  public init(tone: AtmosphereTone = .neutral) {
    self.tone = tone
  }

  public var body: some View {
    Group {
      if effectiveTone == .off {
        VocalisColor.background.color
      } else {
        mesh
      }
    }
    .vocalisAnimation(.ambient, value: effectiveTone)
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }

  private var effectiveTone: AtmosphereTone {
    if accessibility.increaseContrast || accessibility.reduceTransparency { return .off }
    if accessibility.reduceMotion && tone != .off { return .neutral }
    return tone
  }

  private var mesh: some View {
    let base = VocalisColor.background.color
    let blobs = blobColors
    return MeshGradient(
      width: 3,
      height: 3,
      points: [
        [0, 0], [0.7, 0], [1, 0],
        [0, 0.5], [0.5, 0.5], [1, 0.5],
        [0, 1], [0.5, 1], [1, 1],
      ],
      colors: [
        blobs.leading, blobs.top, base,
        base, base, base,
        base, base, blobs.trailing,
      ]
    )
  }

  private var blobColors: (leading: Color, top: Color, trailing: Color) {
    let lilac = Self.color(.lilac)
    let teal = Self.color(.paleTeal)
    switch effectiveTone {
    case .neutral, .off:
      return (VocalisColor.atmosphereNeutral.color, teal, lilac)
    case .warm:
      return (VocalisColor.atmosphereWarm.color, teal, lilac)
    case .cool:
      return (VocalisColor.atmosphereCool.color, teal, lilac)
    case .mixed:
      return (VocalisColor.atmosphereWarm.color, teal, VocalisColor.atmosphereCool.color)
    case .grey:
      let grey = Self.color(.grey)
      return (grey, grey, grey)
    }
  }

  private static func color(_ tint: AtmosphereTint) -> Color {
    Color.vocalisAdaptive { tint.value(for: $0) }
  }
}
