#if DEBUG
  import VocalisContracts

  /// In-memory fake for ``OnboardingStateStore``.
  public actor FakeOnboardingStateStore: OnboardingStateStore {
    public nonisolated var origin: ServiceOrigin { .fake }

    private var state: OnboardingState

    /// Starts as a first run by default; pass ``completed`` to skip onboarding.
    public init(state: OnboardingState = OnboardingState()) {
      self.state = state
    }

    /// A finished onboarding.
    public static let completed = OnboardingState(
      completedSteps: Set(OnboardingStep.allCases), isCompleted: true)

    public func onboardingState() async throws(RepositoryError) -> OnboardingState { state }

    public func completeOnboardingStep(_ step: OnboardingStep) async throws(RepositoryError) {
      state.completedSteps.insert(step)
    }

    public func setAccessibilityPreferences(_ preferences: AccessibilityPreferences)
      async throws(RepositoryError)
    {
      state.accessibility = preferences
    }

    public func completeOnboarding() async throws(RepositoryError) {
      state.isCompleted = true
    }
  }
#endif
