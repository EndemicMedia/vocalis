import VocalisContracts

#if canImport(UIKit)
  import UIKit

  /// Draws a ``ConversationDocument`` as an A4 PDF with real, selectable text.
  public enum ConversationPDFRenderer {
    private static let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    private static let margin: CGFloat = 56

    public static func data(for document: ConversationDocument) -> Data {
      let storage = NSTextStorage(attributedString: attributedText(document))
      let layout = NSLayoutManager()
      storage.addLayoutManager(layout)
      let body = page.insetBy(dx: margin, dy: margin)
      let renderer = UIGraphicsPDFRenderer(bounds: page)
      return renderer.pdfData { context in
        var drawn = 0
        repeat {
          let container = NSTextContainer(size: body.size)
          container.lineFragmentPadding = 0
          layout.addTextContainer(container)
          let range = layout.glyphRange(for: container)
          context.beginPage()
          layout.drawGlyphs(forGlyphRange: range, at: body.origin)
          // Nothing fitted: stop instead of adding empty pages for ever.
          guard range.length > 0 else { break }
          drawn = NSMaxRange(range)
        } while drawn < layout.numberOfGlyphs
      }
    }

    private static func attributedText(_ document: ConversationDocument) -> NSAttributedString {
      let result = NSMutableAttributedString()
      func add(
        _ text: String, size: CGFloat, weight: UIFont.Weight = .regular,
        secondary: Bool = false, indent: CGFloat = 0, after: CGFloat = 8
      ) {
        let style = NSMutableParagraphStyle()
        style.firstLineHeadIndent = indent
        style.headIndent = indent
        style.paragraphSpacing = after
        // A line separator keeps the user's line breaks inside one paragraph.
        let joined = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
          .joined(separator: "\u{2028}")
        result.append(
          NSAttributedString(
            string: joined + "\n",
            attributes: [
              .font: UIFont.systemFont(ofSize: size, weight: weight),
              .foregroundColor: secondary ? UIColor.darkGray : UIColor.black,
              .paragraphStyle: style,
            ]))
      }
      for block in document.blocks {
        switch block {
        case .title(let text):
          add(text, size: 22, weight: .bold)
        case .heading(let text):
          add(text, size: 17, weight: .semibold)
        case .subheading(let text):
          add(text, size: 14, weight: .semibold, after: 4)
        case .note(let text):
          add(text, size: 11, secondary: true)
        case .paragraph(let text):
          add(text, size: 13)
        case .bullets(let items):
          for item in items {
            add("\u{2022} " + item, size: 13, indent: 10, after: 4)
          }
        case .line(let time, let text, let details):
          add(
            (time.map { $0 + "  " } ?? "") + text, size: 13,
            after: details.isEmpty ? 10 : 2)
          for (index, detail) in details.enumerated() {
            add(
              detail, size: 11, secondary: true, indent: 14,
              after: index == details.count - 1 ? 10 : 2)
          }
        }
      }
      return result
    }
  }
#endif
