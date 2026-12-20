/// Launch flags the composition root reads from the process.
///
/// UI tests select ``AppRunMode/test`` with any one of:
/// - launch argument `--vocalis-test-mode` (canonical; use it in new tests)
/// - launch argument `UITEST_MODE=1` (alias)
/// - launch environment variable `UITEST_MODE` set to `1` (alias)
///
/// Anything else, including no flags, selects ``AppRunMode/live``.
public struct LaunchOptions: Sendable, Equatable {
  /// Launch argument that selects test mode.
  public static let testModeArgument = "--vocalis-test-mode"

  /// Environment variable that selects test mode when set to
  /// ``testModeEnvironmentValue``.
  public static let testModeEnvironmentKey = "UITEST_MODE"

  /// The only value of ``testModeEnvironmentKey`` that selects test mode.
  public static let testModeEnvironmentValue = "1"

  /// Run mode selected by the flags.
  public let runMode: AppRunMode

  /// Creates options with an explicit run mode.
  public init(runMode: AppRunMode) {
    self.runMode = runMode
  }

  /// Parses process arguments and environment.
  ///
  /// Matching is exact: `--vocalis-test-mode=1`, `UITEST_MODE=true` or
  /// `UITEST_MODE=0` keep live mode. Unknown flags are ignored.
  public init(arguments: [String], environment: [String: String]) {
    let environmentPair = "\(Self.testModeEnvironmentKey)=\(Self.testModeEnvironmentValue)"
    let argumentSelectsTest =
      arguments.contains(Self.testModeArgument) || arguments.contains(environmentPair)
    let environmentSelectsTest =
      environment[Self.testModeEnvironmentKey] == Self.testModeEnvironmentValue
    self.runMode = argumentSelectsTest || environmentSelectsTest ? .test : .live
  }
}
