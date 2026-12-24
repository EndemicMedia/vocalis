import Foundation
import Observation
import VocalisContracts

/// State of the grouped history screen: conversations, search, delete with
/// Undo and export (`20-ui-specification.md`, section 6.6).
///
/// Loading, speaking, saving a phrase and clearing are those of
/// ``HistoryViewModel``, which it wraps.
///
/// A deletion hides the item at once and is written only when Undo goes away:
/// call ``commitPendingDeletion()`` when the user leaves the screen or the app
/// leaves the front. The actions here commit it themselves.
@MainActor
@Observable
public final class ConversationHistoryViewModel {
  public let base: HistoryViewModel
  public let conversationRepository: (any ConversationRepository)?
  public let exporter: (any HistoryExporting)?

  /// Saved conversation records.
  public private(set) var conversations: [Conversation] = []

  /// Search text as typed. It filters what is already loaded.
  public var searchText = ""

  /// The group the user opened.
  public private(set) var selectedGroupID: String?

  /// The deletion that Undo would take back.
  public private(set) var pendingDeletion: HistoryDeletion?

  /// Deletions being written: still hidden, no longer undoable.
  private var committing: [HistoryDeletion] = []

  /// Failure of a conversation call.
  private var conversationError: RepositoryError?

  // MARK: Export state

  /// The group being exported, or `nil` outside export.
  public private(set) var exportGroupID: String?
  public private(set) var exportChoices = HistoryExportChoices()
  public private(set) var exportFile: HistoryExportFile?
  public private(set) var exportFailed = false

  public init(
    historyRepository: any HistoryRepository,
    settingsRepository: any SettingsRepository,
    conversationRepository: (any ConversationRepository)? = nil,
    ttsService: (any TTSService)? = nil,
    phraseRepository: (any PhraseRepository)? = nil,
    exporter: (any HistoryExporting)? = nil
  ) {
    self.base = HistoryViewModel(
      historyRepository: historyRepository, settingsRepository: settingsRepository,
      ttsService: ttsService, phraseRepository: phraseRepository)
    self.conversationRepository = conversationRepository
    self.exporter = exporter
  }

  // MARK: Derived state

  public var error: RepositoryError? { conversationError ?? base.error }

  private var deletions: [HistoryDeletion] {
    committing + (pendingDeletion.map { [$0] } ?? [])
  }

  /// The groups to list, newest first.
  public func groups(calendar: Calendar = .autoupdatingCurrent) -> [HistoryBrowseGroup] {
    HistoryBrowse.groups(
      entries: base.entries, conversations: conversations, deletions: deletions,
      query: SearchQuery(searchText), calendar: calendar)
  }

  /// Whether no sentence and no conversation is left, search aside.
  public var isStoreEmpty: Bool {
    HistoryBrowse.groups(
      entries: base.entries, conversations: conversations, deletions: deletions
    ).isEmpty
  }

  public var showsLoadingState: Bool { base.isLoading && !base.hasLoaded }

  private var isSettled: Bool { base.hasLoaded && error == nil }

  public var showsDisabledState: Bool { isSettled && !base.isHistoryEnabled && isStoreEmpty }

  public var showsDisabledBanner: Bool { base.showsDisabledBanner && !isStoreEmpty }

  public var showsEmptyState: Bool { isSettled && base.isHistoryEnabled && isStoreEmpty }

  /// Whether the summary of a group can be deleted. A store with history off
  /// refuses to rewrite a conversation, so the action is not offered then.
  public var canDeleteSummary: Bool { conversationRepository != nil && base.isHistoryEnabled }

  // MARK: Loading

  public func load() async {
    await base.load()
    await loadConversations()
  }

  private func loadConversations() async {
    guard let conversationRepository else { return }
    do {
      conversations = try await conversationRepository.conversations()
      conversationError = nil
    } catch let failure {
      conversationError = failure
    }
  }

  // MARK: Selection

  public func select(_ groupID: String?) async {
    selectedGroupID = groupID
    exportGroupID = nil
    exportFile = nil
    await commitPendingDeletion()
  }

  // MARK: Speak and save

  public func speak(_ entry: HistoryEntry) async {
    await commitPendingDeletion()
    _ = await base.speak(entry)
  }

  public func saveAsPhrase(_ entry: HistoryEntry) async {
    await commitPendingDeletion()
    _ = await base.saveAsPhrase(entry)
  }

  // MARK: Delete and Undo

  /// Hides what `deletion` removes and offers Undo. An earlier deletion is
  /// written first.
  public func delete(_ deletion: HistoryDeletion) async {
    let previous = pendingDeletion
    if let previous { committing.append(previous) }
    pendingDeletion = deletion
    if let speaking = base.speakingEntryID, deletion.removes(entry: speaking) {
      await base.stopSpeaking()
    }
    if let previous { await write(previous) }
  }

  public func undoDeletion() {
    pendingDeletion = nil
  }

  /// Writes the pending deletion; Undo is gone from this call on.
  public func commitPendingDeletion() async {
    guard let deletion = pendingDeletion else { return }
    pendingDeletion = nil
    committing.append(deletion)
    await write(deletion)
  }

  /// Writes one deletion already listed in ``committing``. On failure the item
  /// shows again with the error.
  private func write(_ deletion: HistoryDeletion) async {
    var failure: RepositoryError?
    switch deletion {
    case .entry(let id):
      if await !base.deleteEntry(id: id) { failure = base.error }
    case .group(_, let conversationID, let entryIDs):
      if let conversationID, let conversationRepository {
        do {
          try await conversationRepository.deleteConversation(id: conversationID)
        } catch let error {
          failure = error
        }
      } else {
        for id in entryIDs {
          if await !base.deleteEntry(id: id) { failure = base.error }
        }
      }
    case .summary(let conversationID):
      if let conversationRepository,
        var record = conversations.first(where: { $0.id == conversationID })
      {
        record.summary = nil
        do {
          if try await conversationRepository.saveConversation(record) == .historyDisabled {
            failure = .undoUnavailable
          }
        } catch let error {
          failure = error
        }
      }
    }
    await load()
    if let index = committing.firstIndex(of: deletion) {
      committing.remove(at: index)
    }
    // Something already gone is what the user asked for.
    if let failure, case .notFound = failure {
      base.clearError()
    } else if let failure {
      conversationError = failure
    }
  }

  /// Deletes everything, after the screen's confirmation.
  public func clearAll() async {
    pendingDeletion = nil
    exportGroupID = nil
    exportFile = nil
    selectedGroupID = nil
    if await base.clearAll() {
      await loadConversations()
    }
  }

  // MARK: Export

  public func startExport(of group: HistoryBrowseGroup) async {
    await commitPendingDeletion()
    selectedGroupID = group.id
    exportChoices = HistoryExportChoices()
    exportGroupID = group.id
    makeExportFile()
  }

  public func setExportChoices(_ choices: HistoryExportChoices) {
    guard choices != exportChoices else { return }
    exportChoices = choices
    makeExportFile()
  }

  public func endExport() {
    exportGroupID = nil
    exportFile = nil
    exportFailed = false
  }

  /// Writes the file of the group being exported, with all of its sentences,
  /// whatever the search shows.
  public func makeExportFile() {
    exportFile = nil
    exportFailed = false
    guard let exporter, let exportGroupID,
      let group = HistoryBrowse.groups(
        entries: base.entries, conversations: conversations, deletions: deletions
      ).first(where: { $0.id == exportGroupID })
    else { return }
    let request = HistoryExportRequest(
      conversation: group.record, entries: group.group.entries,
      isSinglePhrases: group.conversationID == nil, date: group.startedAt,
      choices: exportChoices)
    do {
      exportFile = try exporter.makeFile(for: request)
    } catch {
      exportFailed = true
    }
  }
}
