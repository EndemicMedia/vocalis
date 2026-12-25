import CoreData
import Foundation
import SwiftData
import VocalisContracts

/// Opens the local store (`ModelContainer`) for this build (V2-T03, V4-T09).
///
/// `VocalisContracts` owns the `DataSchemaVersion` numbering; this target
/// owns the version it currently writes, ``currentSchemaVersion`` (v3).
/// Opening a store means:
///
/// 1. Create/open the SwiftData container at ``currentSchema`` with
///    ``VocalisMigrationPlan``. A fresh store starts empty at v2; an older
///    store migrates forward through the plan's lightweight stages.
/// 2. Read the schema version stamp in the store. No stamp means a fresh
///    store, so stamp it with ``currentSchemaVersion`` in a single save.
///    A stamp equal to ``currentSchemaVersion`` is left as is, which makes
///    reopening idempotent. A stamp from an older version is advanced to
///    ``currentSchemaVersion`` after the plan migrated the data.
/// 3. Refuse, without modifying the store, when the stamp is unreadable
///    (below 1 or duplicated: `RepositoryError/storeCorrupted`) or newer
///    than this build supports (`RepositoryError/schemaTooNew`).
///
/// Nothing here deletes or recreates a store file on failure: a store this
/// build cannot read is left on disk untouched for a future build to open.
/// Errors carry versions only, never user content (NFR-023); concrete
/// SwiftData errors are mapped to `RepositoryError` and never leak out.
///
/// Error mapping: the stamp cannot be read before the container opens, so a
/// file store SwiftData cannot open is classified by the schema version in its
/// metadata: newer is `schemaTooNew` (checked before opening, so it is never
/// touched), older is `migrationFailed`, none readable is `storeCorrupted`,
/// and the current one is `storageFailure`. In memory it is `storageFailure`.
public enum PersistenceStoreFactory {
  /// The schema version this build writes: v3, the conversation schema.
  public static let currentSchemaVersion: DataSchemaVersion = .initial.next.next

  /// SwiftData schema of ``currentSchemaVersion``, with the plan below.
  public static var currentSchema: Schema {
    Schema(versionedSchema: VocalisSchemaV3.self)
  }

  /// Creates an in-memory store at v3, stamped and ready for tests.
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
    let exists = FileManager.default.fileExists(atPath: storeURL.path)
    let written = exists ? modelVersion(ofStoreAt: storeURL) : nil
    if let written {
      try validateStoredVersion(written)
    }
    let container = try makeContainer(
      configuration: ModelConfiguration(schema: currentSchema, url: storeURL),
      failureError: openFailure(storedVersion: written)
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
  ///   ``currentSchemaVersion``. Older versions are accepted because
  ///   ``VocalisMigrationPlan`` migrates them forward before the stamp is
  ///   advanced.
  public static func validateStoredVersion(
    _ version: DataSchemaVersion
  ) throws(RepositoryError) {
    if version > currentSchemaVersion {
      throw .schemaTooNew(stored: version, supported: currentSchemaVersion)
    }
  }

  /// The schema version the store file says it was written with.
  private static func modelVersion(ofStoreAt url: URL) -> DataSchemaVersion? {
    let metadata = try? NSPersistentStoreCoordinator.metadataForPersistentStore(
      type: .sqlite, at: url)
    let identifiers = metadata?[NSStoreModelVersionIdentifiersKey] as? [String]
    let major = identifiers?.first?.split(separator: ".").first.flatMap { Int($0) }
    return major.flatMap(DataSchemaVersion.init(rawValue:))
  }

  private static func openFailure(storedVersion: DataSchemaVersion?) -> RepositoryError {
    guard let storedVersion else { return .storeCorrupted }
    guard storedVersion < currentSchemaVersion else { return .storageFailure }
    return .migrationFailed(from: storedVersion, to: currentSchemaVersion)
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
        VocalisSchemaV2.SchemaVersionRecord(version: currentSchemaVersion)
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
    if version > currentSchemaVersion {
      throw .schemaTooNew(stored: version, supported: currentSchemaVersion)
    }
    guard version < currentSchemaVersion else {
      return
    }
    // The container opened, so the migration plan already migrated the data.
    // Only the stamp write is left.
    record.versionRaw = currentSchemaVersion.rawValue
    record.updatedAt = Date()
    do {
      try context.save()
    } catch {
      throw RepositoryError.storageFailure
    }
  }

  private static func stamp(
    in context: ModelContext
  ) throws(RepositoryError) -> VocalisSchemaV2.SchemaVersionRecord? {
    let records: [VocalisSchemaV2.SchemaVersionRecord]
    do {
      records = try context.fetch(
        FetchDescriptor<VocalisSchemaV2.SchemaVersionRecord>()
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
