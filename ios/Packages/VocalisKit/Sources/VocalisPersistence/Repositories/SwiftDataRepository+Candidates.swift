import Foundation
import SwiftData
import VocalisContracts

// MARK: - CandidateSaving

extension SwiftDataRepository {
  /// Records `selection` in history and, in the same write, its content-free
  /// expansion audit row (FR-035, FR-063, FR-100).
  ///
  /// The history entry keeps the fragment, the selected text verbatim, model
  /// provenance, the user-authored flag and the style name. The audit row
  /// keeps the candidate rank, edited flag and guardrail summary but no text.
  /// When history is off, nothing is written and the result is
  /// ``HistoryAppendResult/historyDisabled`` (FR-066).
  ///
  /// - Throws: the validation errors of ``CandidateSelection/validate()``
  ///   before any write, or a store error. A failed save rolls the history
  ///   entry, the audit row and the retention trim back together
  ///   (NFR-014).
  @discardableResult
  public func recordInHistory(
    _ selection: CandidateSelection
  ) async throws(RepositoryError) -> HistoryAppendResult {
    try selection.validate()
    let draft = selection.historyDraft()
    return try mutate { context throws(RepositoryError) in
      guard try isHistoryEnabled(in: context) else {
        return (.historyDisabled, false)
      }
      let entry = HistoryEntry(
        id: UUID(),
        text: draft.text,
        language: draft.language,
        source: draft.source,
        createdAt: draft.spokenAt ?? now(),
        inputText: draft.inputText,
        modelMetadata: draft.modelMetadata,
        isUserAuthored: draft.isUserAuthored,
        styleName: draft.styleName,
        conversationID: draft.conversationID,
        speaker: draft.speaker,
        heardText: draft.heardText
      )
      context.insert(VocalisSchemaV3.HistoryRecord(entry: entry))
      context.insert(
        VocalisSchemaV2.ExpansionActivityRecord(
          activity: ExpansionActivity(
            occurredAt: entry.createdAt,
            historyEntryID: entry.id,
            selection: selection,
            outcome: .recorded
          )))
      try trimHistory(in: context)
      return (.recorded(entry), true)
    }
  }

  /// Saves `selection` as a phrase-bank item with source
  /// ``PhraseSource/savedFromUtterance`` (FR-067).
  ///
  /// The phrase text is the selected text verbatim; the history entry is not
  /// touched.
  @discardableResult
  public func saveAsPhrase(
    _ selection: CandidateSelection,
    isFavorite: Bool
  ) async throws(RepositoryError) -> PhraseItem {
    try selection.validate()
    return try addPhrase(
      selection.phraseContent(),
      source: PhraseSaveSource.savedFromUtterance,
      isFavorite: isFavorite
    )
  }
}

// MARK: - Expansion activity audit

extension SwiftDataRepository {
  /// Appends one content-free audit row and returns it.
  ///
  /// - Throws: ``RepositoryError/storageFailure`` when the save fails; nothing
  ///   is written then.
  @discardableResult
  public func recordExpansionActivity(
    _ activity: ExpansionActivity
  ) throws(RepositoryError) -> ExpansionActivity {
    try mutate { context throws(RepositoryError) in
      context.insert(VocalisSchemaV2.ExpansionActivityRecord(activity: activity))
      return (activity, true)
    }
  }

  /// Every audit row, newest first.
  public func expansionActivities() throws(RepositoryError) -> [ExpansionActivity] {
    let context = ModelContext(container)
    return try activityRecords(in: context)
      .compactMap(\.activity)
      .sorted(by: ExpansionActivity.precedesInList)
  }

  /// The audit row with `id`, if any.
  public func expansionActivity(id: UUID) throws(RepositoryError) -> ExpansionActivity? {
    let context = ModelContext(container)
    return try activityRecords(in: context)
      .first { $0.id == id }?
      .activity
  }

  /// Every audit row. Damaged rows are kept and surface as `nil` snapshots.
  func activityRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV2.ExpansionActivityRecord] {
    do {
      return try context.fetch(
        FetchDescriptor<VocalisSchemaV2.ExpansionActivityRecord>()
      )
    } catch {
      throw .storageFailure
    }
  }
}

// MARK: - Candidate feedback hooks

extension SwiftDataRepository {
  /// Appends one local feedback row and returns it. The V5 UI calls this.
  ///
  /// - Throws: ``RepositoryError/storageFailure`` when the save fails; nothing
  ///   is written then.
  @discardableResult
  public func recordCandidateFeedback(
    _ feedback: CandidateFeedback
  ) throws(RepositoryError) -> CandidateFeedback {
    try mutate { context throws(RepositoryError) in
      context.insert(VocalisSchemaV2.CandidateFeedbackRecord(feedback: feedback))
      return (feedback, true)
    }
  }

  /// Every feedback row, newest first.
  public func candidateFeedback() throws(RepositoryError) -> [CandidateFeedback] {
    let context = ModelContext(container)
    return try feedbackRecords(in: context)
      .compactMap(\.feedback)
      .sorted(by: CandidateFeedback.precedesInList)
  }

  /// Every feedback row. Damaged rows are kept and surface as `nil` snapshots.
  func feedbackRecords(
    in context: ModelContext
  ) throws(RepositoryError) -> [VocalisSchemaV2.CandidateFeedbackRecord] {
    do {
      return try context.fetch(
        FetchDescriptor<VocalisSchemaV2.CandidateFeedbackRecord>()
      )
    } catch {
      throw .storageFailure
    }
  }
}
