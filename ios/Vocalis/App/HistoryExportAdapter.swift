import Foundation
import VocalisContracts
import VocalisExportImport
import VocalisFeatures

/// Writes History exports with `VocalisExportImport`, in the language of the
/// app's user.
struct ConversationHistoryExporter: HistoryExporting {
  @MainActor
  func makeFile(for request: HistoryExportRequest) throws -> HistoryExportFile {
    let language = LanguageTag(rawValue: Locale.preferredLanguages.first ?? "en") ?? .english
    let strings = ConversationExportStrings.strings(for: language)
    let choices = request.choices
    let document = ConversationExport.document(
      conversation: request.conversation,
      entries: request.entries,
      options: ConversationExportOptions(
        includesOwnWords: choices.includesOwnWords,
        includesTimes: choices.includesTimes,
        includesSummary: choices.includesSummary),
      strings: strings,
      isSinglePhrases: request.isSinglePhrases)
    let data: Data
    switch choices.format {
    case .pdf:
      data = ConversationPDFRenderer.data(for: document)
    case .markdown:
      data = Data(ConversationExport.markdown(document).utf8)
    }
    return HistoryExportFile(
      data: data,
      fileName: ConversationExport.fileName(
        date: request.date, fileExtension: choices.format.fileExtension, strings: strings),
      format: choices.format)
  }
}
