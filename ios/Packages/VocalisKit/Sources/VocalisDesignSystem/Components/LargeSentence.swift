import SwiftUI

/// The one sentence of Focus: `display`, smaller if it would be too tall
/// (`20` section 6.2.15). Never cut: the smallest size takes the height it needs.
public struct LargeSentence: View {
  private let text: String

  public init(_ text: String) {
    self.text = text
  }

  public var body: some View {
    HeightProposal(height: 280) {
      ViewThatFits(in: .vertical) {
        sentence(.display)
        sentence(.largeTitle)
        sentence(.title)
      }
    }
  }

  private func sentence(_ token: VocalisTypography) -> some View {
    Text(verbatim: text)
      .vocalisFont(token)
      .foregroundStyle(VocalisColor.textPrimary.color)
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// Offers its child a height, which a scroll view does not, and then takes only
/// what the child uses.
private struct HeightProposal: Layout {
  let height: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    subviews.first?.sizeThatFits(offer(proposal.width)) ?? .zero
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    subviews.first?.place(at: bounds.origin, proposal: offer(bounds.width))
  }

  private func offer(_ width: CGFloat?) -> ProposedViewSize {
    ProposedViewSize(width: width, height: height)
  }
}
