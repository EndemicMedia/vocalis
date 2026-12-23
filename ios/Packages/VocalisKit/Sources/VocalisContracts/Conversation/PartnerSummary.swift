import Foundation

/// Summarises what the other people said, on the device (owner decision 8).
public protocol PartnerSummarizing: AppService {
  /// `nil` when no summary can be made. Never throws.
  func summarize(newLines: [String], previous: String?, language: LanguageTag) async -> String?
}

/// Everything that may be stored about other people: a summary, and nothing
/// that can hold their transcript or their voice.
public struct PartnerSummaryRecord: Codable, Hashable, Sendable {
  public static let maximumLength = 1_000

  public var conversationID: UUID
  public var summary: String

  public init(conversationID: UUID, summary: String) {
    self.conversationID = conversationID
    self.summary = String(summary.prefix(Self.maximumLength))
  }
}
