import Foundation

/// The personalization choices offered in Settings. Name and language live in
/// ``ProfileBasics``.
public struct PersonalizationBasics: Hashable, Sendable, Codable {
  /// How the user wants to sound, or `nil` for no particular style.
  public var style: StyleKind?

  /// The user's own instructions about wording, stored exactly as given.
  /// Empty means none.
  public var instructions: String

  public init(style: StyleKind? = nil, instructions: String = "") {
    self.style = style
    self.instructions = instructions
  }

  /// - Throws: ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    let limit = StyleContent.maximumInstructionsLength
    guard instructions.count <= limit else { throw .textTooLong(limit: limit) }
  }
}

/// How far the user got through first run.
public struct FirstRunProgress: Hashable, Sendable, Codable {
  /// The notice about what stays on the iPad was read.
  public var noticeAccepted: Bool
  /// First run finished or was skipped, and does not show again.
  public var isCompleted: Bool

  public init(noticeAccepted: Bool = false, isCompleted: Bool = false) {
    self.noticeAccepted = noticeAccepted
    self.isCompleted = isCompleted
  }

  public static let finished = FirstRunProgress(noticeAccepted: true, isCompleted: true)
}
