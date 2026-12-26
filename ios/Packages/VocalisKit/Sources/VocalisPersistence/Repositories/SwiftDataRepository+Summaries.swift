import Foundation
import SwiftData
import VocalisContracts

// MARK: - Summaries, kept outside the store

extension SwiftDataRepository {
  func storedSummaries() throws(RepositoryError) -> [UUID: ConversationSummary] {
    guard let summariesFile else { return memorySummaries }
    return try summariesFile.load()
  }

  func storeSummaries(_ summaries: [UUID: ConversationSummary]) throws(RepositoryError) {
    guard try storedSummaries() != summaries else { return }
    guard let summariesFile else {
      memorySummaries = summaries
      return
    }
    try summariesFile.save(summaries)
  }

  /// Moves summaries that an earlier build wrote into store rows, which are in
  /// device backup, to the excluded file, then clears what the rows left behind
  /// in the store files. Safe to repeat: it runs at every launch, so a failed
  /// or interrupted cleanup is retried.
  public func moveSummariesOutOfStore() throws(RepositoryError) {
    let previous = try storedSummaries()
    var summaries = previous
    try mutate { context throws(RepositoryError) in
      let rows = try conversationRecords(in: context).filter { $0.summaryData != nil }
      for row in rows {
        guard let conversation = row.conversation else { continue }
        summaries[row.id] = summaries[row.id] ?? conversation.summary
      }
      // The file is written first, so a failure loses nothing.
      try storeSummaries(summaries)
      for row in rows where row.conversation != nil {
        row.summaryData = nil
      }
      return ((), !rows.isEmpty)
    }
    try scrubDeletedText()
  }

  /// Removes what deleted rows left behind in the store files.
  func scrubDeletedText() throws(RepositoryError) {
    if let storeURL { try StoreScrubber.scrub(storeAt: storeURL) }
  }

  /// For after a delete that is already saved: a failed scrub must not report
  /// the delete as failed. The scrub at the next launch tries again.
  func scrubAfterDelete() {
    try? scrubDeletedText()
  }

  /// Drops the summaries of conversations that no longer exist. Safe to repeat.
  func pruneSummaries() throws(RepositoryError) {
    let kept = Set(try conversationRecords(in: ModelContext(container)).map(\.id))
    try storeSummaries(try storedSummaries().filter { kept.contains($0.key) })
  }

  private var summariesFile: SummariesFile? {
    storeURL.map { SummariesFile(url: LocalDataFiles.summariesURL(forStoreAt: $0)) }
  }

  /// `nil` for an in-memory store.
  private var storeURL: URL? {
    guard let configuration = container.configurations.first,
      !configuration.isStoredInMemoryOnly
    else { return nil }
    return configuration.url
  }
}
