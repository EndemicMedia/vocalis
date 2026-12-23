import Foundation
import VocalisContracts

/// What goes into an export. What was spoken is always in.
public struct ConversationExportOptions: Hashable, Sendable {
  /// Adds "My words: ..." under a sentence that differs from them.
  public var includesOwnWords: Bool

  /// Adds the time of each sentence.
  public var includesTimes: Bool

  /// Adds the summary. Off by default: it is about other people too.
  public var includesSummary: Bool

  public init(
    includesOwnWords: Bool = true,
    includesTimes: Bool = true,
    includesSummary: Bool = false
  ) {
    self.includesOwnWords = includesOwnWords
    self.includesTimes = includesTimes
    self.includesSummary = includesSummary
  }
}

/// The content of an export, shared by the Markdown and PDF writers.
///
/// Another person's words can only appear inside the summary: history holds no
/// line of theirs.
public struct ConversationDocument: Hashable, Sendable {
  public enum Block: Hashable, Sendable {
    case title(String)
    case heading(String)
    case subheading(String)

    /// Secondary text such as the date or a notice.
    case note(String)
    case paragraph(String)
    case bullets([String])

    /// One sentence the user said.
    case line(time: String?, text: String, details: [String])
  }

  public var blocks: [Block]

  public init(blocks: [Block]) {
    self.blocks = blocks
  }
}

/// Builds and writes conversation exports (FR-124). Pure and offline.
public enum ConversationExport {
  /// The document for one group of history.
  ///
  /// - Parameters:
  ///   - conversation: The saved record, or `nil` when there is none.
  ///   - entries: The entries to export, in any order; written oldest first.
  ///   - isSinglePhrases: Titles the file as phrases outside a conversation.
  public static func document(
    conversation: Conversation?,
    entries: [HistoryEntry],
    options: ConversationExportOptions = ConversationExportOptions(),
    strings: ConversationExportStrings = .english,
    isSinglePhrases: Bool = false,
    timeZone: TimeZone = .current
  ) -> ConversationDocument {
    let ordered = Array(entries.sorted(by: HistoryEntry.precedesInList).reversed())
    var blocks: [ConversationDocument.Block] = []
    let fallback = isSinglePhrases ? strings.singlePhrasesTitle : strings.conversationTitle
    blocks.append(.title(conversation?.title ?? fallback))
    if let date = conversation?.startedAt ?? ordered.first?.createdAt {
      blocks.append(.note(day(date, timeZone)))
    }

    if options.includesSummary, let summary = conversation?.summary, !summary.isEmpty {
      blocks.append(.heading(strings.summaryHeading))
      blocks.append(.note(strings.summaryNote))
      if let topic = summary.topic {
        blocks.append(.subheading(strings.topicHeading))
        blocks.append(.paragraph(topic))
      }
      let parts = [
        (strings.agreedHeading, summary.agreed),
        (strings.promisedHeading, summary.userPromised),
        (strings.openHeading, summary.openQuestions),
      ]
      for (heading, items) in parts where !items.isEmpty {
        blocks.append(.subheading(heading))
        blocks.append(.bullets(items))
      }
    }

    blocks.append(.heading(strings.saidHeading))
    blocks.append(.note(strings.othersNotKept))
    for entry in ordered {
      var details: [String] = []
      if options.includesOwnWords,
        let own = entry.heardText ?? entry.inputText,
        own != entry.text
      {
        details.append("\(strings.ownWordsLabel): \(own)")
      }
      if entry.speaker == .ownVoice {
        details.append("(\(strings.ownVoiceLabel))")
      }
      blocks.append(
        .line(
          time: options.includesTimes ? time(entry.createdAt, timeZone) : nil,
          text: entry.text,
          details: details))
    }
    return ConversationDocument(blocks: blocks)
  }

  /// The document as Markdown, ending in a newline. All content is escaped.
  public static func markdown(_ document: ConversationDocument) -> String {
    var chunks: [String] = []
    var previousWasLine = false
    for block in document.blocks {
      var isLine = false
      let chunk: String
      switch block {
      case .title(let text):
        chunk = "# " + inline(text)
      case .heading(let text):
        chunk = "## " + inline(text)
      case .subheading(let text):
        chunk = "### " + inline(text)
      case .note(let text):
        chunk = "_" + inline(text) + "_"
      case .paragraph(let text):
        chunk = lines(text, indent: "")
      case .bullets(let items):
        chunk = items.map { "- " + lines($0, indent: "  ") }.joined(separator: "\n")
      case .line(let time, let text, let details):
        var parts = [(time.map { "**\($0)** " } ?? "") + lines(text, indent: "  ")]
        parts += details.map { lines($0, indent: "  ") }
        chunk = "- " + parts.joined(separator: "\\\n  ")
        isLine = true
      }
      if !chunks.isEmpty {
        chunks.append(isLine && previousWasLine ? "\n" : "\n\n")
      }
      chunks.append(chunk)
      previousWasLine = isLine
    }
    return chunks.joined() + "\n"
  }

  /// "Vocalis conversation 2026-12-23.md". Never holds the title, so nothing
  /// private shows in a file list.
  public static func fileName(
    date: Date,
    fileExtension: String,
    strings: ConversationExportStrings = .english,
    timeZone: TimeZone = .current
  ) -> String {
    "\(strings.fileNameStem) \(day(date, timeZone)).\(fileExtension)"
  }

  // MARK: - Formatting

  private static func components(_ date: Date, _ timeZone: TimeZone) -> DateComponents {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
  }

  private static func padded(_ value: Int?, _ width: Int = 2) -> String {
    let digits = String(value ?? 0)
    return String(repeating: "0", count: max(0, width - digits.count)) + digits
  }

  private static func day(_ date: Date, _ timeZone: TimeZone) -> String {
    let parts = components(date, timeZone)
    return "\(padded(parts.year, 4))-\(padded(parts.month))-\(padded(parts.day))"
  }

  private static func time(_ date: Date, _ timeZone: TimeZone) -> String {
    let parts = components(date, timeZone)
    return "\(padded(parts.hour)):\(padded(parts.minute))"
  }

  // MARK: - Markdown escaping

  /// Characters that can start Markdown or HTML anywhere in a line.
  private static let special: Set<Character> = [
    "\\", "`", "*", "_", "[", "]", "<", ">", "#", "|", "~", "&",
  ]

  /// One line with no active Markdown.
  private static func escape(_ line: Substring) -> String {
    var result = ""
    for character in line.trimmingCharacters(in: .whitespaces) {
      if special.contains(character) {
        result.append("\\")
      }
      result.append(character)
    }
    // Markers that only count at the start of a line.
    if let first = result.first, "-+=".contains(first) {
      return "\\" + result
    }
    let digits = result.prefix { $0.isASCII && $0.isNumber }
    let rest = result.dropFirst(digits.count)
    if !digits.isEmpty, let marker = rest.first, marker == "." || marker == ")" {
      return digits + "\\" + rest
    }
    return result
  }

  /// A heading or note: line breaks become spaces.
  private static func inline(_ text: String) -> String {
    text.split(whereSeparator: \.isNewline).map { escape($0) }.joined(separator: " ")
  }

  /// Body text: every line break survives as a hard break.
  private static func lines(_ text: String, indent: String) -> String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
      .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
      .map { escape($0) }
      .joined(separator: "\\\n" + indent)
  }
}
