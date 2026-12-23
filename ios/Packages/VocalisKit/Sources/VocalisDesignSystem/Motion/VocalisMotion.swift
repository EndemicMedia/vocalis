import SwiftUI

/// Motion tokens (`20-ui-specification.md`, section 7.1). Feature code never
/// writes a duration or a curve.
public enum VocalisMotion: Sendable, CaseIterable {
  /// Press, selection tint, the copy check mark, focus ring.
  case quick
  /// Content appearing, a list changing.
  case standard
  /// A control becoming a panel; the lens.
  case morph
  /// A stage opening or closing.
  case stage
  /// A reading changing.
  case calm
  /// The atmosphere changing tint.
  case ambient
  /// What every token becomes under Reduce Motion: opacity only.
  case reduced

  /// Duration in seconds; for springs, the response duration.
  public var duration: Double {
    switch self {
    case .quick: 0.15
    case .standard: 0.30
    case .morph: 0.45
    case .stage: 0.50
    case .calm: 0.6
    case .ambient: 2.0
    case .reduced: 0.2
    }
  }

  /// Spring bounce. Never above 0.12.
  public var bounce: Double {
    switch self {
    case .morph: 0.12
    case .stage: 0.10
    case .quick, .standard, .calm, .ambient, .reduced: 0
    }
  }

  /// The token that applies with the Reduce Motion setting.
  public func resolved(reduceMotion: Bool) -> VocalisMotion {
    reduceMotion ? .reduced : self
  }

  /// The animation of this token.
  public func animation(reduceMotion: Bool) -> Animation {
    let token = resolved(reduceMotion: reduceMotion)
    switch token {
    case .quick: return .easeOut(duration: token.duration)
    case .standard: return .smooth(duration: token.duration)
    case .morph, .stage: return .spring(duration: token.duration, bounce: token.bounce)
    case .calm, .ambient, .reduced: return .easeInOut(duration: token.duration)
    }
  }
}

/// `withAnimation` through a token. Pass `vocalisAccessibility.reduceMotion`.
@MainActor
public func withVocalisAnimation<Result>(
  _ token: VocalisMotion,
  reduceMotion: Bool,
  _ body: () throws -> Result
) rethrows -> Result {
  try withAnimation(token.animation(reduceMotion: reduceMotion), body)
}

extension View {
  /// Animates changes of `value` with a token, honouring Reduce Motion.
  public func vocalisAnimation<V: Equatable>(_ token: VocalisMotion, value: V) -> some View {
    modifier(VocalisAnimationModifier(token: token, value: value))
  }
}

private struct VocalisAnimationModifier<V: Equatable>: ViewModifier {
  @Environment(\.vocalisAccessibility) private var accessibility

  let token: VocalisMotion
  let value: V

  func body(content: Content) -> some View {
    content.animation(token.animation(reduceMotion: accessibility.reduceMotion), value: value)
  }
}
