import Foundation
import SwiftData
import VocalisContracts

/// Opens the local store (`ModelContainer`) for this build (V2-T03).
///
/// `VocalisContracts` owns the `DataSchemaVersion` numbering; this target
/// owns the version it currently writes, ``currentSchemaVersion`` (v1).
/// Opening a store means:
///
/// 1. Create/open the SwiftData container at ``currentSchema`` with
///    ``VocalisMigrationPlan``. A fresh store starts empty at v1; an older
///    store migrates forward through the plan's stages (none yet in v1).
/// 2. Read the schema version stamp in the store. No stamp means a fresh
///    store, so stamp it with ``currentSchemaVersion`` in a single save.
///    A stamp equal to ``currentSchemaVersion`` is left as is, which makes
///    reopening idempotent.
/// 3. Refuse, without modifying the store, when the stamp is unreadable
///    (below 1 or duplicated: `RepositoryError/storeCorrupted`) or newer
///    than this build supports (`RepositoryError/schemaTooNew`).
///
/// Nothing here deletes or recreates a store file on failure: a store this
/// build cannot read is left on disk untouched for a future build to open.
/// Errors carry versions only, never user content (NFR-023); concrete
/// SwiftData errors are mapped to `RepositoryError` and never leak out.
///
/// Error mapping: a store SwiftData cannot open (including a failed
/// migration stage) surfaces as `storeCorrupted` (file store) or
/// `storageFailure` (in-memory), because the stamp cannot be read before the
/// container opens. `migrationFailed` is thrown only when a readable stamp is
/// older than this build supports.
///
/// When a v2 schema lands, `ensureVersionStamp` must also advance the stamp
/// after the migration plan ran (the plan stages migrate data; this factory
/// owns the stamp write), and that path needs a test.
public enum PersistenceStoreFactory {
  /// The schema version this build writes: v1, the initial schema.
  public static let currentSchemaVersion: DataSchemaVersion = .initial

  /// SwiftData schema of ``currentSchemaVersion``, with the plan below.
  public static var currentSchema: Schema {
    Schema(versionedSchema: VocalisSchemaV1.self)
  }

  /// Creates an in-memory store at v1, stamped and ready for tests.
  ///
  /// - Throws: `RepositoryError/storageFailure` if the in-memory container
  ///   or its version stamp cannot be created.
  public static func makeInMemoryContainer() throws(RepositoryError) -> ModelContainer {
    try makeContainer(
      configuration: ModelConfiguration(
        schema: currentSchema,
        isStoredInMemoryOnly: true
      ),
      failureError: .storageFailure
    )
  }

  /// Opens (creating if needed) the store file at `storeURL`, migrated to
  /// and stamped at ``currentSchemaVersion``.
  ///
  /// The store directory and every store file carry the app data-protection
  /// class (``LocalDataFiles/protection``) before data is served: the
  /// directory is protected before the container opens, so files SQLite
  /// creates inherit it, and the store plus its sidecars are protected again
  /// after the version stamp is written (V2-T07, NFR-021).
  ///
  /// - Throws: `RepositoryError/schemaTooNew` for a store stamped by a
  ///   newer build, `RepositoryError/storeCorrupted` for an unreadable
  ///   stamp or a store file SwiftData cannot open at any known schema,
  ///   `RepositoryError/storageFailure` for other stamp read/write or file
  ///   protection failures. In every failure case the store is left
  ///   untouched.
  public static func makeContainer(storeURL: URL) throws(RepositoryError) -> ModelContainer {
    do {
      try LocalDataFiles.applyProtection(toStoreAt: storeURL)
    } catch {
      throw .storageFailure
    }
    let container = try makeContainer(
      configuration: ModelConfiguration(schema: currentSchema, url: storeURL),
      failureError: .storeCorrupted
    )
    do {
      try LocalDataFiles.applyProtection(toStoreAt: storeURL)
    } catch {
      throw .storageFailure
    }
    return container
  }

  /// The version stamped in `container`, if it has been stamped.
  ///
  /// - Throws: `RepositoryError/storeCorrupted` for an unreadable or
  ///   duplicated stamp, `RepositoryError/schemaTooNew` for a stamp newer
  ///   than this build, `RepositoryError/storageFailure` when the stamp
  ///   cannot be read.
  public static func storedVersion(
    in container: ModelContainer
  ) throws(RepositoryError) -> DataSchemaVersion? {
    guard let record = try stamp(in: ModelContext(container)) else {
      return nil
    }
    guard let version = record.schemaVersion else {
      throw .storeCorrupted
    }
    try validateStoredVersion(version)
    return version
  }

  /// Checks a stamped version against what this build writes.
  ///
  /// - Throws: `RepositoryError/schemaTooNew` when `version` is newer than
  ///   ``currentSchemaVersion``; `RepositoryError/migrationFailed` when it
  ///   is older and no plan stage in this build advances it (unreachable
  ///   while v1 is current, since v1 is the first version).
  public static func validateStoredVersion(
    _ version: DataSchemaVersion
  ) throws(RepositoryError) {
    if version > currentSchemaVersion {
      throw .schemaTooNew(stored: version, supported: currentSchemaVersion)
    }
    if version < currentSchemaVersion {
      throw .migrationFailed(from: version, to: currentSchemaVersion)
    }
  }

  private static func makeContainer(
    configuration: ModelConfiguration,
    failureError: RepositoryError
  ) throws(RepositoryError) -> ModelContainer {
    let container: ModelContainer
    do {
      container = try ModelContainer(
        for: currentSchema,
        migrationPlan: VocalisMigrationPlan.self,
        configurations: [configuration]
      )
    } catch {
      throw failureError
    }
    try ensureVersionStamp(in: ModelContext(container))
    return container
  }

  private static func ensureVersionStamp(
    in context: ModelContext
  ) throws(RepositoryError) {
    guard let record = try stamp(in: context) else {
      context.insert(
        VocalisSchemaV1.SchemaVersionRecord(version: currentSchemaVersion)
      )
      do {
        try context.save()
      } catch {
        throw RepositoryError.storageFailure
      }
      return
    }
    guard let version = record.schemaVersion else {
      throw .storeCorrupted
    }
    try validateStoredVersion(version)
  }

  private static func stamp(
    in context: ModelContext
  ) throws(RepositoryError) -> VocalisSchemaV1.SchemaVersionRecord? {
    let records: [VocalisSchemaV1.SchemaVersionRecord]
    do {
      records = try context.fetch(
        FetchDescriptor<VocalisSchemaV1.SchemaVersionRecord>()
      )
    } catch {
      throw RepositoryError.storageFailure
    }
    guard records.count <= 1 else {
      throw .storeCorrupted
    }
    return records.first
  }
}
