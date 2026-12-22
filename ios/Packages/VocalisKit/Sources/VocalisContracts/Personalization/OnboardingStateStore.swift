/// Steps of first-run onboarding, in display order (FR-001, FR-002, FR-007).
public enum OnboardingStep: String, Sendable, Hashable, Codable, CaseIterable {
  case privacy
  case language
  case accessibility
  case modelSetup
  case profile
}

/// Accessibility setup chosen by the user (FR-007). The system settings still
/// apply; these only ask for more.
public struct AccessibilityPreferences: Hashable, Sendable, Codable {
  public var usesLargeTargets: Bool
  public var usesHighContrast: Bool
  public var reducesMotion: Bool
  public var showsVoiceOverGuidance: Bool

  public init(
    usesLargeTargets: Bool = false,
    usesHighContrast: Bool = false,
    reducesMotion: Bool = false,
    showsVoiceOverGuidance: Bool = false
  ) {
    self.usesLargeTargets = usesLargeTargets
    self.usesHighContrast = usesHighContrast
    self.reducesMotion = reducesMotion
    self.showsVoiceOverGuidance = showsVoiceOverGuidance
  }
}

/// Persisted onboarding progress. The chosen language and display name live in
/// ``SettingsRepository``.
public struct OnboardingState: Hashable, Sendable, Codable {
  public var completedSteps: Set<OnboardingStep>
  /// Onboarding finished and must not replay.
  public var isCompleted: Bool
  public var accessibility: AccessibilityPreferences

  public init(
    completedSteps: Set<OnboardingStep> = [],
    isCompleted: Bool = false,
    accessibility: AccessibilityPreferences = AccessibilityPreferences()
  ) {
    self.completedSteps = completedSteps
    self.isCompleted = isCompleted
    self.accessibility = accessibility
  }

  /// First step not yet completed, or `nil` when none is left.
  public var nextStep: OnboardingStep? {
    isCompleted ? nil : OnboardingStep.allCases.first { !completedSteps.contains($0) }
  }
}

/// Onboarding persistence. Atomic, durable, offline. A personalization reset
/// does not touch it.
public protocol OnboardingStateStore: AppService {
  func onboardingState() async throws(RepositoryError) -> OnboardingState

  func completeOnboardingStep(_ step: OnboardingStep) async throws(RepositoryError)

  func setAccessibilityPreferences(_ preferences: AccessibilityPreferences)
    async throws(RepositoryError)

  /// Marks onboarding finished.
  func completeOnboarding() async throws(RepositoryError)
}
