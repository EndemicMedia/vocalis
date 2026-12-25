#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hook that scripts the fake faithfulness judge for UI
  /// tests. No production code reads it.
  ///
  /// `VOCALIS_UITEST_JUDGE` is a comma-separated list of verdicts, consumed in
  /// order by the fake: `faithful`, `unfaithful` (added content), `unsure`
  /// (timed out). The single value `unavailable` wires a judge that is not
  /// available on the device. With the key unset there is no judge at all, so
  /// Quick and Live are not offered, exactly as before.
  public struct UITestJudgeConfiguration: Sendable {
    public static let key = "VOCALIS_UITEST_JUDGE"
    public static let unavailableValue = "unavailable"

    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    public static var current: UITestJudgeConfiguration { UITestJudgeConfiguration() }

    /// Scripted verdicts, in order. Unknown tokens are ignored.
    public var verdicts: [FaithfulnessVerdict] {
      tokens.compactMap { token in
        switch token {
        case "faithful": .faithful
        case "unfaithful": .unfaithful([.addedContent])
        case "unsure": .unsure(.timedOut)
        default: nil
        }
      }
    }

    /// The fake judge for this launch, or `nil` when none is configured.
    public func makeJudge() -> ScriptedFaithfulnessJudge? {
      guard !tokens.isEmpty else { return nil }
      return ScriptedFaithfulnessJudge(verdicts, isAvailable: tokens != [Self.unavailableValue])
    }

    private var tokens: [String] {
      (environment[Self.key] ?? "").split(separator: ",")
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        .filter { !$0.isEmpty }
    }
  }
#endif
