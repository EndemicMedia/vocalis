import Foundation
import VocalisContracts

/// The life of other people's words (owner decision 8, `18` section 7.3): used
/// live from memory, summarised on the device, then deleted. Only
/// ``PartnerSummaryRecord`` can leave this type for storage.
///
/// Deliberately not `Codable`, so the lines cannot be persisted by accident.
public struct PartnerSummaryLifecycle: Hashable, Sendable {
  /// New lines before the summary is brought up to date.
  public static let refreshInterval = 4
  /// A summary containing a line at least this long verbatim is a transcript,
  /// not a summary, and is not accepted.
  public static let verbatimLimit = 40

  /// One summarising job. `generation` makes a late answer detectable.
  public struct Request: Hashable, Sendable {
    public var generation: Int
    public var lines: [String]
    public var previous: String?
  }

  public private(set) var conversationID: UUID?
  /// Other people's words, in memory only.
  public private(set) var lines: [String] = []
  public private(set) var summary: String?
  private var summarisedCount = 0
  private var pending: Int?
  private var generation = 0

  public init() {}

  public mutating func begin(conversationID: UUID) {
    wipe()
    self.conversationID = conversationID
  }

  /// Adds a line and returns a job when the summary is due.
  public mutating func add(_ line: String) -> Request? {
    guard conversationID != nil, !line.allSatisfy(\.isWhitespace) else { return nil }
    lines.append(line)
    return lines.count - summarisedCount >= Self.refreshInterval ? refresh() : nil
  }

  /// A job for every line not yet summarised, or `nil` when there is none or
  /// one is already running.
  public mutating func refresh() -> Request? {
    guard pending == nil, lines.count > summarisedCount else { return nil }
    generation += 1
    pending = lines.count
    return Request(
      generation: generation, lines: Array(lines[summarisedCount...]), previous: summary)
  }

  /// A result for a job from before a clear or an end is dropped.
  public mutating func receive(_ text: String?, generation: Int) {
    guard generation == self.generation, let upTo = pending else { return }
    pending = nil
    guard let text, !text.allSatisfy(\.isWhitespace),
      !lines.contains(where: { $0.count >= Self.verbatimLimit && text.contains($0) })
    else { return }
    summary = String(text.prefix(PartnerSummaryRecord.maximumLength))
    summarisedCount = upTo
  }

  public var record: PartnerSummaryRecord? {
    guard let conversationID, let summary else { return nil }
    return PartnerSummaryRecord(conversationID: conversationID, summary: summary)
  }

  /// Deletes the words and keeps the conversation open: "Clear what was said",
  /// device lock or the time away. Returns what may be stored. Needs no model.
  public mutating func clearLines() -> PartnerSummaryRecord? {
    lines = []
    summarisedCount = 0
    pending = nil
    generation += 1
    return record
  }

  /// Ends the conversation: deletes everything held and returns what may be
  /// stored.
  public mutating func end() -> PartnerSummaryRecord? {
    let result = record
    wipe()
    return result
  }

  private mutating func wipe() {
    conversationID = nil
    lines = []
    summary = nil
    summarisedCount = 0
    pending = nil
    generation += 1
  }
}
