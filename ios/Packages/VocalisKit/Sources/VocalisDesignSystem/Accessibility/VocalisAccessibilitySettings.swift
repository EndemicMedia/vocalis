import SwiftUI

#if os(iOS)
  import UIKit
#endif

/// What the design system reads instead of the system's read-only environment
/// values, so tests and launch keys can replace them (section 10.3).
public struct VocalisAccessibilitySettings: Equatable, Sendable {
  public var reduceMotion: Bool
  public var reduceTransparency: Bool
  public var increaseContrast: Bool
  public var differentiateWithoutColor: Bool
  public var buttonShapes: Bool
  public var dimFlashingLights: Bool
  /// VoiceOver, Switch Control or AssistiveTouch.
  public var assistiveTechnologyRunning: Bool

  public init(
    reduceMotion: Bool = false,
    reduceTransparency: Bool = false,
    increaseContrast: Bool = false,
    differentiateWithoutColor: Bool = false,
    buttonShapes: Bool = false,
    dimFlashingLights: Bool = false,
    assistiveTechnologyRunning: Bool = false
  ) {
    self.reduceMotion = reduceMotion
    self.reduceTransparency = reduceTransparency
    self.increaseContrast = increaseContrast
    self.differentiateWithoutColor = differentiateWithoutColor
    self.buttonShapes = buttonShapes
    self.dimFlashingLights = dimFlashingLights
    self.assistiveTechnologyRunning = assistiveTechnologyRunning
  }
}

extension EnvironmentValues {
  @Entry fileprivate var vocalisAccessibilityOverride: VocalisAccessibilitySettings? = nil

  /// The system's settings, unless a test or a launch key replaced them.
  /// AssistiveTouch and "prefers cross-fade" are only added by
  /// `vocalisSystemAccessibility()`, which the root view applies.
  public var vocalisAccessibility: VocalisAccessibilitySettings {
    get {
      vocalisAccessibilityOverride
        ?? VocalisAccessibilitySettings(
          reduceMotion: accessibilityReduceMotion,
          reduceTransparency: accessibilityReduceTransparency,
          increaseContrast: colorSchemeContrast == .increased,
          differentiateWithoutColor: accessibilityDifferentiateWithoutColor,
          buttonShapes: accessibilityShowButtonShapes,
          dimFlashingLights: accessibilityDimFlashingLights,
          assistiveTechnologyRunning: accessibilityVoiceOverEnabled
            || accessibilitySwitchControlEnabled
        )
    }
    set { vocalisAccessibilityOverride = newValue }
  }
}

extension View {
  /// Apply once at the root: adds the two settings that SwiftUI's environment
  /// does not carry.
  public func vocalisSystemAccessibility() -> some View {
    modifier(VocalisSystemAccessibilityModifier())
  }
}

private struct VocalisSystemAccessibilityModifier: ViewModifier {
  @Environment(\.vocalisAccessibility) private var accessibility

  func body(content: Content) -> some View {
    content.environment(\.vocalisAccessibility, resolved)
  }

  private var resolved: VocalisAccessibilitySettings {
    var settings = accessibility
    #if os(iOS)
      settings.reduceMotion = settings.reduceMotion || UIAccessibility.prefersCrossFadeTransitions
      settings.assistiveTechnologyRunning =
        settings.assistiveTechnologyRunning || UIAccessibility.isAssistiveTouchRunning
    #endif
    return settings
  }
}
