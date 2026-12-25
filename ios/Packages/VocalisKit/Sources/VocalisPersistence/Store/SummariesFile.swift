import Foundation
import VocalisContracts

/// Summaries by conversation ID: the only stored trace of other people's words,
/// excluded from device backup until H11 answers (decision D16).
struct SummariesFile {
  let url: URL

  func load() throws(RepositoryError) -> [UUID: ConversationSummary] {
    guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
    let data: Data
    do {
      data = try Data(contentsOf: url)
    } catch {
      throw .storageFailure
    }
    do {
      return try JSONDecoder().decode([UUID: ConversationSummary].self, from: data)
    } catch {
      // Unreadable for good, and it holds other people's words: it goes, so
      // nothing stays behind and history keeps working.
      try save([:])
      return [:]
    }
  }

  /// Removes the file when there is nothing to keep.
  func save(_ summaries: [UUID: ConversationSummary]) throws(RepositoryError) {
    do {
      guard !summaries.isEmpty else {
        if FileManager.default.fileExists(atPath: url.path) {
          try FileManager.default.removeItem(at: url)
        }
        return
      }
      let data = try JSONEncoder().encode(summaries)
      #if os(iOS)
        try data.write(
          to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      #else
        try data.write(to: url, options: .atomic)
      #endif
      try excludeFromBackup()
    } catch {
      throw .storageFailure
    }
  }

  /// An atomic write makes a new file, so this follows every write.
  private func excludeFromBackup() throws {
    var file = url
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try file.setResourceValues(values)
  }
}
