import Foundation
import SwiftData

/// Forward-only migration plan for the Vocalis store (V2-T03, NFR-046).
///
/// Registered schemas, oldest first: v1 only. There is no v0 schema and no
/// unversioned store: a fresh install (or a store file with nothing in it)
/// is created directly at v1 by SwiftData, then stamped with
/// `DataSchemaVersion.initial` by `PersistenceStoreFactory`. That empty to
/// v1 step is the initial migration; no stage runs for it.
///
/// When a v2 schema lands, append its `VersionedSchema` after v1 and add one
/// stage per step (`MigrationStage.lightweight` or `.custom`), oldest step
/// first. Never edit `VocalisSchemaV1`, never add a backward stage, and
/// stamp the new `DataSchemaVersion` only after the stage succeeds, so a
/// failure mid-migration leaves the previous stamp (and data) intact and
/// surfaces `RepositoryError/migrationFailed` instead of silent data loss.
public enum VocalisMigrationPlan: SchemaMigrationPlan {
  /// Schemas this plan knows, oldest first.
  public static var schemas: [any VersionedSchema.Type] {
    [VocalisSchemaV1.self]
  }

  /// Migration stages between consecutive schemas. Empty while v1 is the
  /// only schema: creating a fresh store at v1 needs no stage.
  public static var stages: [MigrationStage] {
    []
  }
}
