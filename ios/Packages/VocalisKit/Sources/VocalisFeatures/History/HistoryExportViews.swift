import SwiftUI
import UniformTypeIdentifiers
import VocalisDesignSystem

#if canImport(UIKit)
  import PDFKit
  import UIKit
#endif

/// The export file for `ShareLink`. It is written only once the user picks a
/// target in the share sheet; the app never learns where it goes.
struct HistoryShareFile: Transferable {
  let file: HistoryExportFile

  static var transferRepresentation: some TransferRepresentation {
    FileRepresentation(exportedContentType: .pdf) { try $0.written() }
      .exportingCondition { $0.file.format == .pdf }
    FileRepresentation(
      exportedContentType: UTType(filenameExtension: "md", conformingTo: .plainText) ?? .plainText
    ) { try $0.written() }
    .exportingCondition { $0.file.format == .markdown }
  }

  private func written() throws -> SentTransferredFile {
    SentTransferredFile(try HistoryExportTemporaryFiles.write(file))
  }
}

/// The real file: the PDF pages, or the Markdown as text.
struct HistoryExportPreview: View {
  let file: HistoryExportFile

  var body: some View {
    switch file.format {
    case .markdown:
      text
    case .pdf:
      #if canImport(UIKit)
        HistoryPDFPreview(data: file.data)
      #else
        text
      #endif
    }
  }

  private var text: some View {
    ScrollView {
      Text(verbatim: String(decoding: file.data, as: UTF8.self))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .vocalisPadding(VocalisSpacing.m)
    }
    .vocalisBackground(.surface)
  }
}

#if canImport(UIKit)
  private struct HistoryPDFPreview: UIViewRepresentable {
    let data: Data

    final class Coordinator {
      var shown: Data?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PDFView {
      let view = PDFView()
      view.autoScales = true
      view.accessibilityIgnoresInvertColors = true
      return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
      guard context.coordinator.shown != data else { return }
      context.coordinator.shown = data
      view.document = PDFDocument(data: data)
    }
  }
#endif
