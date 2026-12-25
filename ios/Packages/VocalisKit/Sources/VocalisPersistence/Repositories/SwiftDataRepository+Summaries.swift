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

  /// Drops the summaries of conversations that no longer exist. Safe to repeat.
  func pruneSummaries() throws(RepositoryError) {
    let kept = Set(try conversationRecords(in: ModelContext(container)).map(\.id))
    try storeSummaries(try storedSummaries().filter { kept.contains($0.key) })
  }

  private var summariesFile: SummariesFile? {
    guard let configuration = container.configurations.first,
      !configuration.isStoredInMemoryOnly
    else { return nil }
    return SummariesFile(url: LocalDataFiles.summariesURL(forStoreAt: configuration.url))
  }
}
