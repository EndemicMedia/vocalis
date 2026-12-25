import Foundation
import SQLite3
import VocalisContracts

/// Rewrites the store so that deleted values do not stay in its files.
///
/// SQLite keeps removed bytes in free space and in the write-ahead log until it
/// happens to reuse them. `VACUUM` rebuilds the database from the live rows and
/// the truncating checkpoint empties the log.
enum StoreScrubber {
  private static let busyTimeoutMilliseconds: Int32 = 5_000

  static func scrub(storeAt url: URL) throws(RepositoryError) {
    var database: OpaquePointer?
    defer { sqlite3_close(database) }
    guard
      sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
      sqlite3_busy_timeout(database, busyTimeoutMilliseconds) == SQLITE_OK,
      sqlite3_exec(database, "VACUUM", nil, nil, nil) == SQLITE_OK,
      sqlite3_wal_checkpoint_v2(database, nil, SQLITE_CHECKPOINT_TRUNCATE, nil, nil) == SQLITE_OK
    else { throw .storageFailure }
  }
}
