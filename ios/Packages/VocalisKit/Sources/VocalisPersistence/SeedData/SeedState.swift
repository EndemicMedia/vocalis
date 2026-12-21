import Foundation
import VocalisContracts

/// What the seed runner recorded after a successful run (V2-T05).
///
/// It is the durable memory that makes seeding idempotent: ``installedIDs``
/// keeps every seed ever installed, including ones the user deleted since, so
/// a deleted starter phrase is never re-added. ``version`` is the
/// ``SeedCatalog/version`` the record describes; a newer catalog only adds
/// phrases whose IDs are not listed.
public struct SeedState: Equatable, Sendable, Codable {
  /// Catalog version this record describes.
  public let version: Int

  /// IDs of every starter phrase installed so far. Never shrinks.
  public let installedIDs: Set<UUID>

  /// Creates a record.
  public init(version: Int, installedIDs: Set<UUID>) {
    self.version = version
    self.installedIDs = installedIDs
  }
}

/// Persists ``SeedState`` between launches (V2-T05).
///
/// The live app writes a JSON file next to the store. Tests use an in-memory
/// conformer, and the protocol keeps the seed runner independent of both.
public protocol SeedStateStore: Sendable {
  /// The recorded state, or `nil` when seeding never ran.
  ///
  /// - Throws: ``RepositoryError/storeCorrupted`` for unreadable content;
  ///   ``RepositoryError/storageFailure`` for any other read failure.
  func load() throws(RepositoryError) -> SeedState?

  /// Records `state` completely or throws and changes nothing.
  ///
  /// - Throws: ``RepositoryError/storageFailure`` when it cannot be written.
  func save(_ state: SeedState) throws(RepositoryError)
}
