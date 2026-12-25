#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hooks that let UI tests script the speech input.
  ///
  /// Keys:
  /// - `VOCALIS_UITEST_SPEECH_READINESS`: `denied` makes the microphone
  ///   unavailable, so listening never starts. Anything else is ready.
  /// - `VOCALIS_UITEST_PARTNER_SAYS`: what other people say when listening
  ///   starts, lines separated by `|`.
  ///
  /// No production code reads these keys.
  public struct UITestSpeechConfiguration: Sendable {
    public static let readinessKey = "VOCALIS_UITEST_SPEECH_READINESS"
    public static let partnerSaysKey = "VOCALIS_UITEST_PARTNER_SAYS"

    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    public static var current: UITestSpeechConfiguration { UITestSpeechConfiguration() }

    public var readiness: SpeechReadiness {
      environment[Self.readinessKey] == "denied" ? .microphoneDenied : .ready
    }

    public var partnerLines: [String] {
      (environment[Self.partnerSaysKey] ?? "").split(separator: "|").map(String.init)
    }

    /// - Parameter alsoHeard: more lines heard when listening starts, after the
    ///   ones of ``partnerLines`` (see ``UITestTalkConfiguration``).
    public func makeSpeechInput(answers: [STTResult], alsoHeard: [String] = []) -> FakeSpeechInput {
      FakeSpeechInput(
        readiness: readiness, answers: answers, heardWhenListeningStarts: partnerLines + alsoHeard)
    }
  }
#endif
