import Foundation

/// Strings of the grouped history screen and of export. Same table and same
/// source as the other history strings.
public enum HistoryBrowseStringKey {
  public static let conversation = "history.group.conversation"
  public static let conversationWith = "history.group.conversationWith"
  public static let singlePhrases = "history.group.singlePhrases"
  public static let today = "history.day.today"
  public static let yesterday = "history.day.yesterday"
  public static let minutesOne = "history.meta.minutes.one"
  public static let minutesMany = "history.meta.minutes.many"
  public static let saidOne = "history.meta.said.one"
  public static let saidMany = "history.meta.said.many"
  public static let choose = "history.detail.choose"
  public static let back = "history.detail.back"
  public static let deleteConversation = "history.detail.deleteConversation"
  public static let deleteGroup = "history.detail.deleteGroup"
  public static let summaryTitle = "history.summary.title"
  public static let summaryDelete = "history.summary.delete"
  public static let summaryTopic = "history.summary.topic"
  public static let summaryAgreed = "history.summary.agreed"
  public static let summaryPromised = "history.summary.promised"
  public static let summaryOpen = "history.summary.open"
  public static let saidHeading = "history.detail.said"
  public static let ownWords = "history.row.ownWords"
  public static let deleted = "history.undo.deleted"
  public static let undo = "history.undo.action"
  public static let exportAction = "history.export.action"
  public static let exportTitle = "history.export.title"
  public static let exportFileType = "history.export.fileType"
  public static let exportPDF = "history.export.pdf"
  public static let exportMarkdown = "history.export.markdown"
  public static let exportSpoken = "history.export.spoken"
  public static let exportOwnWords = "history.export.ownWords"
  public static let exportTimes = "history.export.times"
  public static let exportSummary = "history.export.summary"
  public static let exportPreview = "history.export.preview"
  public static let exportShare = "history.export.share"
  public static let exportShareNote = "history.export.shareNote"
  public static let exportFailed = "history.export.failed"
  public static let exportRetry = "history.export.retry"

  public static let all: [String] = [
    conversation, conversationWith, singlePhrases, today, yesterday, minutesOne, minutesMany,
    saidOne, saidMany, choose, back, deleteConversation, deleteGroup, summaryTitle, summaryDelete,
    summaryTopic, summaryAgreed, summaryPromised, summaryOpen, saidHeading, ownWords, deleted,
    undo, exportAction, exportTitle, exportFileType, exportPDF, exportMarkdown, exportSpoken,
    exportOwnWords, exportTimes, exportSummary, exportPreview, exportShare, exportShareNote,
    exportFailed, exportRetry,
  ]
}

extension HistoryStrings {
  public func conversationTitle(partner: String?) -> String {
    guard let partner else { return string(HistoryBrowseStringKey.conversation) }
    return String(format: string(HistoryBrowseStringKey.conversationWith), partner)
  }

  public func minutes(_ count: Int) -> String {
    String(
      format: string(
        count == 1 ? HistoryBrowseStringKey.minutesOne : HistoryBrowseStringKey.minutesMany),
      count)
  }

  public func youSaid(_ count: Int) -> String {
    String(
      format: string(count == 1 ? HistoryBrowseStringKey.saidOne : HistoryBrowseStringKey.saidMany),
      count)
  }

  public func ownWords(_ words: String) -> String {
    String(format: string(HistoryBrowseStringKey.ownWords), words)
  }
}
