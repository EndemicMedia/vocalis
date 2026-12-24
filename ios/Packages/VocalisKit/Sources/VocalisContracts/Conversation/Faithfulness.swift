import Foundation

/// The local second look at a rewrite (`17` section 7.3).
///
/// Conformers never throw: a failure, timeout or unreadable answer is
/// ``FaithfulnessVerdict/unsure(_:)``.
public protocol FaithfulnessJudging: AppService {
  /// Whether a verdict can be expected on this device now. Quick and Live are
  /// offered only when `true`; a judge that is not available still answers
  /// ``FaithfulnessVerdict/unsure(_:)``.
  nonisolated var isAvailable: Bool { get }

  func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict
}

/// What the judge is shown. By design there is no field that can carry another
/// person's words (`18` section 6.3).
public struct FaithfulnessRequest: Hashable, Sendable {
  public static let maximumOwnTurns = 3

  /// The user's own recognised or typed words for this turn.
  public var heard: String
  public var rewrite: String
  public private(set) var recentOwnTurns: [String]
  public var preferences: String
  public var language: LanguageTag

  public init(
    heard: String,
    rewrite: String,
    language: LanguageTag,
    recentOwnTurns: [String] = [],
    preferences: String = ""
  ) {
    self.heard = heard
    self.rewrite = rewrite
    self.language = language
    self.recentOwnTurns = Array(recentOwnTurns.suffix(Self.maximumOwnTurns))
    self.preferences = preferences
  }
}

/// Content-free reasons a rewrite was not judged faithful.
public enum FaithfulnessIssue: String, Hashable, Sendable, CaseIterable {
  case addedContent
  case droppedContent
  case polarityChanged
  case numberChanged
  case nameChanged
  case speechActChanged
  /// The same facts, said in a way the judge would not vouch for.
  case wording
  case other
}

public enum JudgeFailure: String, Hashable, Sendable, CaseIterable {
  case timedOut
  case unparseable
  case unavailable
}

public enum FaithfulnessVerdict: Hashable, Sendable {
  case faithful
  case unfaithful(Set<FaithfulnessIssue>)
  case unsure(JudgeFailure)
}
