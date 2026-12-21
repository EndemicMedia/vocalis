import Foundation
import VocalisContracts

/// JSON-file ``SeedStateStore`` kept next to the store (V2-T05).
///
/// The file holds seed IDs and a catalog version only, never user content, so
/// it is safe to log about and to include in a later delete-all sweep. Writes
/// are atomic: a crash leaves either the old or the new record, never half of
/// one. File protection for it is V2-T07's concern, like the store file.
public struct SeedStateFile: SeedStateStore {
  /// Location of the JSON record, for example
  /// `<Application Support>/Vocalis/SeedState.json`.
  public let url: URL

  /// Creates a store that reads and writes `url`.
  public init(url: URL) {
    self.url = url
  }

  public func load() throws(RepositoryError) -> SeedState? {
    guard FileManager.default.fileExists(atPath: url.path) else {
      return nil
    }
    let data: Data
    do {
      data = try Data(contentsOf: url)
    } catch {
      throw .storageFailure
    }
    do {
      return try JSONDecoder().decode(SeedState.self, from: data)
    } catch {
      throw .storeCorrupted
    }
  }

  public func save(_ state: SeedState) throws(RepositoryError) {
    do {
      let directory = url.deletingLastPathComponent()
      try FileManager.default.createDirectory(
        at: directory,
        withIntermediateDirectories: true
      )
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.sortedKeys]
      let data = try encoder.encode(state)
      try data.write(to: url, options: .atomic)
    } catch {
      throw .storageFailure
    }
  }
}
