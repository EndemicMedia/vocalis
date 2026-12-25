import Foundation

/// Every file the app writes for local data, with the data-protection class
/// they must carry (V2-T07, NFR-021).
///
/// The store is a SwiftData/SQLite database: ``storeFileName`` plus the
/// `-wal`, `-shm` and `-journal` sidecars SQLite creates next to it.
/// ``seedStateFileName`` is the seed runner's record (V2-T05) and
/// ``preferencesFileName`` holds conversation and first-run choices. The app
/// writes no other data files: model artifacts (V7) and export bundles are separate
/// trees.
///
/// The protection class is `.completeUntilFirstUserAuthentication`:
///
/// - It protects the files at rest while the device is off or before the
///   first unlock, and keeps them readable after that even if the device
///   locks again. SQLite checkpoints on suspend and close would fail under
///   `.complete` once the device locks, which risks losing user data for no
///   benefit in this foreground-only app.
/// - It is also the iOS default for the app container, so setting it
///   explicitly and testing it prevents a future write path from silently
///   downgrading to `.none`.
/// - `.complete` can be adopted together with the V8 app-lock and background
///   lifecycle work, when lock-time write paths are designed.
///
/// The class is not enforced by macOS, where package tests run; Foundation
/// still stores and returns the attribute, and iOS enforces it.
public enum LocalDataFiles {
  /// Name of the SwiftData store file.
  public static let storeFileName = "Vocalis.store"

  /// Name of the seed state file written next to the store.
  public static let seedStateFileName = SeedStateFile.fileName

  /// Name of the preferences file written next to the store.
  public static let preferencesFileName = "Preferences.json"

  /// Name of the file holding what was summarised about other people's words.
  /// It is kept apart from the store so that it alone stays out of backups.
  public static let summariesFileName = "Summaries.json"

  /// Data-protection class for every app-written local data file.
  public static let protection: FileProtectionType = .completeUntilFirstUserAuthentication

  /// Store URL inside `directory`.
  public static func storeURL(in directory: URL) -> URL {
    directory.appending(path: storeFileName, directoryHint: .notDirectory)
  }

  /// Seed state URL next to the store at `storeURL`.
  public static func seedStateURL(forStoreAt storeURL: URL) -> URL {
    storeURL.deletingLastPathComponent()
      .appending(path: seedStateFileName, directoryHint: .notDirectory)
  }

  /// Preferences URL next to the store at `storeURL`.
  public static func preferencesURL(forStoreAt storeURL: URL) -> URL {
    storeURL.deletingLastPathComponent()
      .appending(path: preferencesFileName, directoryHint: .notDirectory)
  }

  /// Summaries URL next to the store at `storeURL`.
  public static func summariesURL(forStoreAt storeURL: URL) -> URL {
    storeURL.deletingLastPathComponent()
      .appending(path: summariesFileName, directoryHint: .notDirectory)
  }

  /// SQLite sidecar URLs for the store at `storeURL`.
  ///
  /// `-wal` and `-shm` exist while the store is in write-ahead mode;
  /// `-journal` appears during a rollback-journal transaction.
  public static func sidecarURLs(forStoreAt storeURL: URL) -> [URL] {
    ["-wal", "-shm", "-journal"].map { suffix in
      URL(filePath: storeURL.path + suffix)
    }
  }

  /// Every file the app writes for the store at `storeURL`.
  public static func appWrittenURLs(forStoreAt storeURL: URL) -> [URL] {
    [storeURL] + sidecarURLs(forStoreAt: storeURL)
      + [
        seedStateURL(forStoreAt: storeURL), preferencesURL(forStoreAt: storeURL),
        summariesURL(forStoreAt: storeURL),
      ]
  }

  /// Applies ``protection`` to the store directory and every app-written file
  /// that exists, creating the directory when needed.
  ///
  /// Directories are protected too: on iOS new files inherit a directory's
  /// class, so sidecars created after this call stay protected. Returns the
  /// files that were updated.
  @discardableResult
  public static func applyProtection(
    toStoreAt storeURL: URL,
    fileManager: FileManager = .default
  ) throws -> [URL] {
    let directory = storeURL.deletingLastPathComponent()
    try fileManager.createDirectory(
      at: directory,
      withIntermediateDirectories: true,
      attributes: [.protectionKey: protection]
    )
    try fileManager.setAttributes(
      [.protectionKey: protection],
      ofItemAtPath: directory.path
    )
    var applied: [URL] = []
    for url in appWrittenURLs(forStoreAt: storeURL)
    where fileManager.fileExists(atPath: url.path) {
      try fileManager.setAttributes(
        [.protectionKey: protection],
        ofItemAtPath: url.path
      )
      applied.append(url)
    }
    return applied
  }

  /// Deletes every app-written file for the store at `storeURL` and returns
  /// the URLs it removed.
  ///
  /// This is the file half of delete-all (V8): call it only after the
  /// `ModelContainer` is released, otherwise SQLite may recreate its sidecars.
  /// The directory itself is kept.
  @discardableResult
  public static func deleteAll(
    forStoreAt storeURL: URL,
    fileManager: FileManager = .default
  ) throws -> [URL] {
    var removed: [URL] = []
    for url in appWrittenURLs(forStoreAt: storeURL)
    where fileManager.fileExists(atPath: url.path) {
      try fileManager.removeItem(at: url)
      removed.append(url)
    }
    return removed
  }

  /// The data-protection class on `url`, or `nil` when it carries none.
  public static func protectionClass(
    of url: URL,
    fileManager: FileManager = .default
  ) throws -> FileProtectionType? {
    let attributes = try fileManager.attributesOfItem(atPath: url.path)
    return attributes[.protectionKey] as? FileProtectionType
  }
}
