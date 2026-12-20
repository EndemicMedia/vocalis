import VocalisContracts
import VocalisTestSupport

/// Test wiring: deterministic fakes from `VocalisTestSupport` only.
///
/// Selected by `--vocalis-test-mode` or `UITEST_MODE=1`. This is the only app
/// file that imports `VocalisTestSupport`. Each service slot added by a
/// contract freeze ticket gets its fake here, for example
/// `FakePhraseRepository` in V2-T02.
enum TestComposition {
  /// Builds the environment UI tests run against.
  static func makeEnvironment() -> AppEnvironment {
    AppEnvironment(runMode: .test, services: [FakeAppService()])
  }
}
