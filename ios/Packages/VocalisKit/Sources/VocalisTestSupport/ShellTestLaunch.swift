#if DEBUG
  import VocalisContracts

  /// Launch flags and environments that select test mode, for tests.
  ///
  /// UI test launches only need the argument and environment values; they
  /// cannot import this target (see ``ShellAccessibilityIdentifiers``), so the
  /// hosted tests in `VocalisTests` and the package tests here use these
  /// helpers while `VocalisUITests` keeps the literals. All values derive from
  /// ``LaunchOptions``, so a contract change updates every helper at once.
  public enum ShellTestLaunch {
    /// Canonical launch argument selecting test mode, `--vocalis-test-mode`.
    public static var canonicalArguments: [String] {
      [LaunchOptions.testModeArgument]
    }

    /// Alias launch argument selecting test mode, `UITEST_MODE=1`.
    public static var aliasArguments: [String] {
      ["\(LaunchOptions.testModeEnvironmentKey)=\(LaunchOptions.testModeEnvironmentValue)"]
    }

    /// Environment selecting test mode: `UITEST_MODE` set to `1`.
    public static var environment: [String: String] {
      [LaunchOptions.testModeEnvironmentKey: LaunchOptions.testModeEnvironmentValue]
    }

    /// Options for a launch using the canonical test-mode flag.
    public static func makeOptions() -> LaunchOptions {
      LaunchOptions(arguments: canonicalArguments, environment: [:])
    }

    /// Options parsed from explicit arguments and environment, as the
    /// composition root parses process flags.
    public static func makeOptions(
      arguments: [String],
      environment: [String: String]
    ) -> LaunchOptions {
      LaunchOptions(arguments: arguments, environment: environment)
    }

    /// Test-mode environment wiring only fakes, mirroring the app target's
    /// `TestComposition` for package tests that cannot host the app.
    public static func makeEnvironment() -> AppEnvironment {
      AppEnvironment(runMode: .test, services: [FakeAppService()])
    }

    /// Test-mode environment for the run mode selected by `options`.
    ///
    /// Live options keep live wiring empty here: this target has no live
    /// services, and only the app composition root may wire those.
    public static func makeEnvironment(options: LaunchOptions) -> AppEnvironment {
      switch options.runMode {
      case .test:
        return makeEnvironment()
      case .live:
        return AppEnvironment(runMode: .live)
      }
    }
  }
#endif
