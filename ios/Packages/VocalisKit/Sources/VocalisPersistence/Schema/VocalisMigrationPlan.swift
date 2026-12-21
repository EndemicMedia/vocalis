import Foundation
import SwiftData

/// Forward-only migration plan for the Vocalis store (V2-T03, NFR-046).
///
/// Registered schemas, oldest first: v1, then v2 (V4-T09). A fresh install
/// (or a store file with nothing in it) is created directly at the newest
/// schema by SwiftData, then stamped with the current
/// `DataSchemaVersion` by `PersistenceStoreFactory`.
///
/// v1 to v2 is a lightweight migration: history rows gain optional V4
/// columns and a defaulted user-authored flag, and two new tables are added.
/// The factory advances the version stamp after the plan ran.
///
/// When a v3 schema lands, append its `VersionedSchema` after v2 and add one
/// stage per step (`MigrationStage.lightweight` or `.custom`), oldest step
/// first. Never edit a shipped schema, never add a backward stage, and stamp
/// the new `DataSchemaVersion` only after the stage succeeds, so a failure
/// mid-migration leaves the previous stamp (and data) intact and surfaces
/// `RepositoryError/migrationFailed` instead of silent data loss.
public enum VocalisMigrationPlan: SchemaMigrationPlan {
  /// Schemas this plan knows, oldest first.
  public static var schemas: [any VersionedSchema.Type] {
    [VocalisSchemaV1.self, VocalisSchemaV2.self]
  }

  /// Migration stages between consecutive schemas, oldest step first.
  public static var stages: [MigrationStage] {
    [.lightweight(fromVersion: VocalisSchemaV1.self, toVersion: VocalisSchemaV2.self)]
  }
}
