import SwiftUI

/// The shape of a reading, ported from `mockups/v2/parts.py` (24 by 24 units).
/// Drawn in `textPrimary`; a reading has no colour of its own.
public struct ReadingGlyph: View {
  @ScaledMetric(relativeTo: .title2) private var side: CGFloat = 26

  private let value: ReadingValue

  public init(value: ReadingValue) {
    self.value = value
  }

  public var body: some View {
    // The drawing closure must not depend on the main actor.
    let value = self.value
    return Canvas { context, size in
      let scale = min(size.width, size.height) / 24
      context.scaleBy(x: scale, y: scale)
      let ink = GraphicsContext.Shading.color(VocalisColor.textPrimary.color)
      let thick: Set<ReadingValue> = [.steady, .louder]
      let style = StrokeStyle(
        lineWidth: thick.contains(value) ? 3 : 2,
        lineCap: .round,
        lineJoin: .round,
        dash: [])
      if value == .unclear {
        var ring = Path()
        ring.addEllipse(in: CGRect(x: 3.5, y: 3.5, width: 17, height: 17))
        context.stroke(ring, with: ink, style: StrokeStyle(lineWidth: 2, dash: [3, 3.2]))
      }
      if value == .mixed {
        var half = Path()
        half.addArc(
          center: CGPoint(x: 12, y: 12), radius: 8.5,
          startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        half.closeSubpath()
        context.fill(half, with: ink)
      }
      context.stroke(Self.path(for: value), with: ink, style: style)
    }
    .frame(width: side, height: side)
    .accessibilityHidden(true)
  }

  nonisolated static func path(for value: ReadingValue) -> Path {
    var path = Path()
    func line(_ points: [(CGFloat, CGFloat)]) {
      path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
    }
    func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
      path.addEllipse(
        in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }
    switch value {
    case .positive:
      circle(12, 12, 8.5)
      line([(12, 8), (12, 16)])
      line([(8, 12), (16, 12)])
    case .negative:
      path.addRoundedRect(
        in: CGRect(x: 4, y: 4, width: 16, height: 16), cornerSize: CGSize(width: 2, height: 2))
      line([(8, 12), (16, 12)])
    case .neutral:
      line([(12, 3.5), (20.5, 12), (12, 20.5), (3.5, 12), (12, 3.5)])
    case .mixed:
      circle(12, 12, 8.5)
    case .unclear:
      // A question mark inside the dashed ring.
      path.move(to: CGPoint(x: 9.8, y: 9.6))
      path.addCurve(
        to: CGPoint(x: 13.2, y: 11.6),
        control1: CGPoint(x: 10.3, y: 7), control2: CGPoint(x: 15.6, y: 8.4))
      path.addCurve(
        to: CGPoint(x: 12, y: 13.8),
        control1: CGPoint(x: 12.4, y: 12.1), control2: CGPoint(x: 12, y: 12.6))
      line([(12, 16.4), (12, 16.6)])
    case .formal:
      path.addRoundedRect(
        in: CGRect(x: 4.5, y: 4, width: 15, height: 16),
        cornerSize: CGSize(width: 1.5, height: 1.5))
      line([(8, 9), (16, 9)])
      line([(8, 12.5), (16, 12.5)])
      line([(8, 16), (13, 16)])
    case .casual:
      path.move(to: CGPoint(x: 3, y: 12))
      path.addCurve(
        to: CGPoint(x: 9, y: 12),
        control1: CGPoint(x: 5, y: 6.5), control2: CGPoint(x: 7.5, y: 6.5))
      path.addCurve(
        to: CGPoint(x: 15, y: 12),
        control1: CGPoint(x: 10.5, y: 17.5), control2: CGPoint(x: 13, y: 17.5))
      path.addCurve(
        to: CGPoint(x: 21, y: 11),
        control1: CGPoint(x: 17, y: 7), control2: CGPoint(x: 19, y: 7))
    case .playful:
      line([
        (12, 3.5), (14, 9.5), (20.5, 12), (14, 14.5), (12, 20.5), (10, 14.5), (3.5, 12),
        (10, 9.5), (12, 3.5),
      ])
    case .steady:
      for x: CGFloat in [6, 12, 18] { line([(x, 9), (x, 15)]) }
    case .louder:
      line([(6, 14), (6, 17)])
      line([(12, 10), (12, 17)])
      line([(18, 5), (18, 17)])
    case .faster:
      line([(5, 6), (11, 12), (5, 18)])
      line([(13, 6), (19, 12), (13, 18)])
    case .overlapping:
      circle(9, 12, 5.5)
      circle(15, 12, 5.5)
    }
    return path
  }
}
