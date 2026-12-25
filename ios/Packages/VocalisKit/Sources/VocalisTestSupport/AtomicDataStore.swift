#if DEBUG
  import Foundation
  import VocalisContracts

  /// File-backed store with atomic cutover, for force-quit simulation
  /// (V2-T10).
  ///
  /// Writes go to a staging file first and are then moved over the committed
  /// file in one `replaceItemAt` (or `moveItem` on first write), mirroring
  /// the cutover the production store must make (V2-T03). A test can stage a
  /// write and then simply never commit it: the committed bytes still load
  /// exactly as before, which is the state a relaunch after a force-quit
  /// mid-write must see. The staging file is content-shaped like the
  /// committed file so a crash mid-stage is exercised honestly.
  ///
  /// File names carry no user content. Failures surface as
  /// ``RepositoryError/storageFailure`` and never as partially written data.
  public actor AtomicDataStore {
    /// Name of the committed file inside the directory.
    public static let committedFileName = "local-data-store.json"

    /// Name of the staging file inside the directory.
    public static let stagingFileName = "local-data-store.json.tmp"

    private let directory: URL
    private let fileManager: FileManager

    private var committedURL: URL {
      directory.appendingPathComponent(Self.committedFileName)
    }

    private var stagingURL: URL {
      directory.appendingPathComponent(Self.stagingFileName)
    }

    /// Creates a store rooted at `directory` (created on first write).
    public init(directory: URL, fileManager: FileManager = .default) {
      self.directory = directory
      self.fileManager = fileManager
    }

    /// The committed bytes, or `nil` when nothing was ever committed.
    ///
    /// - Throws: ``RepositoryError/storageFailure`` when the committed file
    ///   exists but cannot be read.
    public func committedData() throws(RepositoryError) -> Data? {
      guard fileManager.fileExists(atPath: committedURL.path) else {
        return nil
      }
      do {
        return try Data(contentsOf: committedURL)
      } catch {
        throw .storageFailure
      }
    }

    /// Whether a staged-but-uncommitted write is sitting in the directory,
    /// as after a force-quit between staging and cutover.
    public func hasStagedData() -> Bool {
      fileManager.fileExists(atPath: stagingURL.path)
    }

    /// Writes `data` to the staging file only. Nothing committed changes.
    ///
    /// - Throws: ``RepositoryError/storageFailure`` on any file-system
    ///   failure; the previously committed bytes stay loadable.
    public func stage(_ data: Data) throws(RepositoryError) {
      do {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: stagingURL, options: [.atomic])
      } catch {
        throw .storageFailure
      }
    }

    /// Atomically replaces the committed bytes with `data`: stage, then one
    /// cutover. Either the old bytes or the new bytes load afterwards, never
    /// a mixture.
    ///
    /// - Throws: ``RepositoryError/storageFailure`` on any file-system
    ///   failure; the previously committed bytes stay loadable.
    public func saveAtomically(_ data: Data) throws(RepositoryError) {
      try stage(data)
      do {
        if fileManager.fileExists(atPath: committedURL.path) {
          _ = try fileManager.replaceItemAt(committedURL, withItemAt: stagingURL)
        } else {
          try fileManager.moveItem(at: stagingURL, to: committedURL)
        }
      } catch {
        // Best effort: leave no staging file claiming a commit that failed.
        try? fileManager.removeItem(at: stagingURL)
        throw .storageFailure
      }
    }

    /// Deletes a staged write without committing it, as launch cleanup
    /// after a force-quit would.
    public func discardStagedData() throws(RepositoryError) {
      guard fileManager.fileExists(atPath: stagingURL.path) else {
        return
      }
      do {
        try fileManager.removeItem(at: stagingURL)
      } catch {
        throw .storageFailure
      }
    }
  }
#endif
