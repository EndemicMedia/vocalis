import SwiftUI
import VocalisDesignSystem

#if canImport(UIKit)
  import PDFKit
  import UIKit
#endif

/// A file waiting for the share sheet.
struct HistoryShareItem: Identifiable {
  let url: URL
  var id: URL { url }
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

  /// The system share sheet. The app never learns where the file goes.
  struct HistoryShareSheet: UIViewControllerRepresentable {
    let url: URL
    let onFinish: @MainActor () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
      let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
      let finish = onFinish
      controller.completionWithItemsHandler = { _, _, _, _ in
        Task { @MainActor in finish() }
      }
      return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
  }
#endif
