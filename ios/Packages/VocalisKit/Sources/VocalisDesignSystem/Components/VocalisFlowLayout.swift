import SwiftUI

/// Lays views out in rows and starts a new row when the next view would not fit.
///
/// Buttons keep their own width. A row is as tall as its tallest view.
public struct VocalisFlowLayout: Layout {
  private let spacing: CGFloat

  public init(spacing: CGFloat) {
    self.spacing = spacing
  }

  public func sizeThatFits(
    proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) -> CGSize {
    arrange(subviews, width: proposal.width ?? .infinity).size
  }

  public func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    let arrangement = arrange(subviews, width: bounds.width)
    for (subview, origin) in zip(subviews, arrangement.origins) {
      subview.place(
        at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
        proposal: .unspecified)
    }
  }

  private struct Arrangement {
    var origins: [CGPoint] = []
    var size: CGSize = .zero
  }

  private func arrange(_ subviews: Subviews, width: CGFloat) -> Arrangement {
    var arrangement = Arrangement()
    var x: CGFloat = 0
    var y: CGFloat = 0
    var rowHeight: CGFloat = 0
    var widest: CGFloat = 0
    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x > 0, x + size.width > width {
        x = 0
        y += rowHeight + spacing
        rowHeight = 0
      }
      arrangement.origins.append(CGPoint(x: x, y: y))
      x += size.width + spacing
      rowHeight = max(rowHeight, size.height)
      widest = max(widest, x - spacing)
    }
    arrangement.size = CGSize(width: widest, height: y + rowHeight)
    return arrangement
  }
}
