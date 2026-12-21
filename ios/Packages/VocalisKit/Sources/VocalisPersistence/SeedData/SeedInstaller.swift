import Foundation
import SwiftData
import VocalisContracts

/// What one ``SeedInstaller/installIfNeeded(into:)`` call did.
public struct SeedInstallResult: Equatable, Sendable {
  /// IDs of the seeds this call inserted, in catalog order.
  public let insertedIDs: [UUID]

  /// The state recorded after the call.
  public let state: SeedState

  /// Creates a result.
  public init(insertedIDs: [UUID], state: SeedState) {
    self.insertedIDs = insertedIDs
    self.state = state
  }

  /// Number of seeds this call inserted.
  public var insertedCount: Int {
    insertedIDs.count
  }
}

/// Installs the curated starter bank once per store (V2-T05).
///
/// Rules:
/// - A fresh store gets every catalog phrase as ``PhraseSource/seeded``, with
///   its language tag, tags and favorite flag, in one atomic save.
/// - Later launches are no-ops: ``SeedState`` lists installed IDs, so
///   existing phrases (edited or not) are never touched and deleted seeds
///   are never re-added.
/// - A newer catalog adds only IDs the state does not list yet.
/// - If the store already contains a seed the state does not list (a state
///   write failed once), every catalog ID counts as installed: re-adding a
///   deleted seed would be worse than missing a newly appended one.
/// - A corrupt state fails closed: nothing is written.
///
/// The installer is meant for app launch, before repositories serve reads;
/// it is not a concurrent write path.
public struct SeedInstaller: Sendable {
  /// The bank to install.
  public let catalog: SeedCatalog

  /// Durable record of what was installed.
  public let stateStore: any SeedStateStore

  /// Creates an installer.
  public init(catalog: SeedCatalog = .current, stateStore: any SeedStateStore) {
    self.catalog = catalog
    self.stateStore = stateStore
  }

  /// Installs missing seeds into `container` and records the result.
  ///
  /// - Throws: ``RepositoryError/storeCorrupted`` when the recorded state is
  ///   unreadable, ``RepositoryError/storageFailure`` when the store or the
  ///   state cannot be read or written, and the validation errors of
  ///   ``PhraseContent/validate()`` when a catalog entry is invalid.
  @discardableResult
  public func installIfNeeded(
    into container: ModelContainer
  ) throws(RepositoryError) -> SeedInstallResult {
    let recorded = try stateStore.load()
    if let recorded, recorded.version > catalog.version {
      // A newer build seeded this store; this build must not add old seeds.
      return SeedInstallResult(insertedIDs: [], state: recorded)
    }

    let context = ModelContext(container)
    context.autosaveEnabled = false
    let existingIDs: Set<UUID>
    do {
      let records = try context.fetch(FetchDescriptor<VocalisSchemaV2.PhraseRecord>())
      existingIDs = Set(records.map(\.id))
    } catch {
      throw .storageFailure
    }

    let catalogIDs = catalog.ids
    var knownIDs = recorded?.installedIDs ?? []
    let untrackedExistingIDs = catalogIDs.intersection(existingIDs)
      .subtracting(knownIDs)
    if !untrackedExistingIDs.isEmpty {
      // Seeds exist that the state does not know: a run inserted them but
      // could not record them. Never re-add the ones the user may have
      // deleted since; treat the whole catalog as installed.
      knownIDs.formUnion(catalogIDs)
    }

    let pending = catalog.phrases.enumerated().filter { _, seed in
      !knownIDs.contains(seed.id) && !existingIDs.contains(seed.id)
    }
    for (_, seed) in pending {
      try seed.content.validate()
    }
    for (index, seed) in pending {
      let date = catalog.createdAt(at: index)
      context.insert(
        VocalisSchemaV2.PhraseRecord(
          item: PhraseItem(
            id: seed.id,
            text: seed.text,
            language: seed.language,
            tags: seed.tags,
            isFavorite: seed.isFavorite,
            source: .seeded,
            createdAt: date,
            updatedAt: date
          )
        )
      )
    }
    if !pending.isEmpty {
      do {
        try context.save()
      } catch {
        context.rollback()
        throw .storageFailure
      }
    }

    let installedIDs =
      knownIDs
      .union(pending.map { $0.element.id })
      .union(catalogIDs.intersection(existingIDs))
    let state = SeedState(version: catalog.version, installedIDs: installedIDs)
    if state != recorded {
      try stateStore.save(state)
    }
    return SeedInstallResult(
      insertedIDs: pending.map { $0.element.id },
      state: state
    )
  }
}
