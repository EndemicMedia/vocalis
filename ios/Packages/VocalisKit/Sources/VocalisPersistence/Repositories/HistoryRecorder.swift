import Foundation
import VocalisContracts

/// Production ``HistoryRecording`` over the app's history store (V3-T07).
///
/// Delegates every validated utterance to the injected ``HistoryRepository``,
/// so the history switch, retention limit, ordering and atomic writes are
/// exactly the repository's. In production that is the app's single
/// `SwiftDataRepository` instance; tests inject the same store type or a fake.
///
/// No utterance text is logged: errors are ``RepositoryError`` values and this
/// type adds no logging of its own (NFR-023).
public struct HistoryRecorder: HistoryRecording {
  /// Always ``ServiceOrigin/live``: this is the real implementation.
  public nonisolated var origin: ServiceOrigin { .live }

  /// Repository receiving validated drafts.
  let repository: any HistoryRepository

  /// Creates the recorder over `repository`.
  ///
  /// - Parameter repository: The app's history repository; pass the same
  ///   store instance used for settings so the history switch is shared.
  public init(repository: any HistoryRepository) {
    self.repository = repository
  }

  /// Validates `utterance` and records its draft in history.
  ///
  /// - Returns: The repository's ``HistoryAppendResult``.
  /// - Throws: Validation errors of ``SpokenUtterance/validate()``, or a store
  ///   error from ``HistoryRepository/appendHistoryEntry(_:)``.
  @discardableResult
  public func record(_ utterance: SpokenUtterance) async throws(RepositoryError)
    -> HistoryAppendResult
  {
    try utterance.validate()
    return try await repository.appendHistoryEntry(utterance.historyDraft())
  }
}
