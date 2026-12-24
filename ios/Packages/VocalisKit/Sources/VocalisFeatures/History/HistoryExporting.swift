import Foundation
import VocalisContracts

/// File types of a conversation export.
public enum HistoryExportFormat: String, CaseIterable, Sendable {
  case pdf
  case markdown

  public var fileExtension: String {
    switch self {
    case .pdf: "pdf"
    case .markdown: "md"
    }
  }
}

/// What goes into the file. What was spoken is always in.
public struct HistoryExportChoices: Hashable, Sendable {
  public var format: HistoryExportFormat
  public var includesOwnWords: Bool
  public var includesTimes: Bool
  /// Off each time an export starts: a summary is about other people too.
  public var includesSummary: Bool

  public init(
    format: HistoryExportFormat = .pdf, includesOwnWords: Bool = true,
    includesTimes: Bool = true, includesSummary: Bool = false
  ) {
    self.format = format
    self.includesOwnWords = includesOwnWords
    self.includesTimes = includesTimes
    self.includesSummary = includesSummary
  }
}

/// One group of history to write as a file.
public struct HistoryExportRequest: Hashable, Sendable {
  public var conversation: Conversation?
  public var entries: [HistoryEntry]
  public var isSinglePhrases: Bool
  public var date: Date
  public var choices: HistoryExportChoices

  public init(
    conversation: Conversation?, entries: [HistoryEntry], isSinglePhrases: Bool,
    date: Date, choices: HistoryExportChoices
  ) {
    self.conversation = conversation
    self.entries = entries
    self.isSinglePhrases = isSinglePhrases
    self.date = date
    self.choices = choices
  }
}

/// The written file. The preview shows `data` (PDF) or `data` as text
/// (Markdown), so it is exactly what is shared.
public struct HistoryExportFile: Hashable, Sendable {
  public var data: Data
  public var fileName: String
  public var format: HistoryExportFormat

  public init(data: Data, fileName: String, format: HistoryExportFormat) {
    self.data = data
    self.fileName = fileName
    self.format = format
  }
}

/// Writes export files. The composition root implements it over
/// `VocalisExportImport`, which this module does not link.
public protocol HistoryExporting: Sendable {
  @MainActor func makeFile(for request: HistoryExportRequest) throws -> HistoryExportFile
}

/// Temporary files handed to the share sheet. They live in one directory that
/// is emptied when the sheet closes; call ``removeAll(in:)`` at launch too.
public enum HistoryExportTemporaryFiles {
  public static var directory: URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("vocalis-export", isDirectory: true)
  }

  /// Writes `file` under its own name and returns the URL.
  public static func write(_ file: HistoryExportFile, in directory: URL = directory) throws -> URL {
    removeAll(in: directory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let url = directory.appendingPathComponent(file.fileName, isDirectory: false)
    #if os(iOS)
      try file.data.write(to: url, options: [.atomic, .completeFileProtection])
    #else
      try file.data.write(to: url, options: [.atomic])
    #endif
    return url
  }

  public static func removeAll(in directory: URL = directory) {
    try? FileManager.default.removeItem(at: directory)
  }
}
