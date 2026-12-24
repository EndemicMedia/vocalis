import Foundation

/// Identifiers of the grouped history screen and of export
/// (`20-ui-specification.md`, section 12.4). Sentence rows keep those of
/// ``HistoryAccessibilityID``.
public enum HistoryBrowseAccessibilityID {
  public static let detail = "history-detail"
  public static let detailEmpty = "history-detail-empty"
  public static let title = "history-title"
  public static let back = "history-back"
  public static let summary = "history-summary"
  public static let summaryDelete = "history-summary-delete"
  public static let deleteConversation = "history-delete-conversation"
  public static let undoBar = "history-undo-bar"
  public static let undoAction = "history-undo-action"
  public static let export = "history-export"
  public static let exportBack = "export-back"
  public static let exportPDF = "export-format-pdf"
  public static let exportMarkdown = "export-format-markdown"
  public static let exportOwnWords = "export-include-own"
  public static let exportTimes = "export-include-times"
  public static let exportSummary = "export-include-summary"
  public static let exportPreview = "export-preview"
  public static let exportShare = "export-share"
  public static let exportFailed = "export-failed"

  public static func conversation(_ id: UUID) -> String {
    "history-conversation-\(id.uuidString)"
  }

  /// `day` is `yyyy-MM-dd`.
  public static func singlePhrases(_ day: String) -> String {
    "history-single-phrases-\(day)"
  }
}
