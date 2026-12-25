#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hooks that script the Talk screen for UI tests and the
  /// screenshot harness: what other people say, how the conversation reads, and
  /// whether first run shows.
  ///
  /// Keys:
  /// - `VOCALIS_UITEST_HEARD`: lines of other people, separated by `|`, heard
  ///   when the microphone starts listening.
  /// - `VOCALIS_UITEST_READING`: `asked` (the last heard line asks the user
  ///   something) or `tense` (the same, with a negative tone). Anything else
  ///   reads as unclear.
  /// - `VOCALIS_UITEST_FIRST_RUN`: `1` shows first run.
  /// - `VOCALIS_UITEST_ANSWER`: `myself` answers by showing sentences large;
  ///   anything else lets Vocalis speak.
  ///
  /// No production code reads these keys.
  public struct UITestTalkConfiguration: Sendable {
    public static let heardKey = "VOCALIS_UITEST_HEARD"
    public static let readingKey = "VOCALIS_UITEST_READING"
    public static let firstRunKey = "VOCALIS_UITEST_FIRST_RUN"
    public static let answerKey = "VOCALIS_UITEST_ANSWER"

    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    public static var current: UITestTalkConfiguration { UITestTalkConfiguration() }

    /// Lines other people say once listening starts.
    public var heardLines: [String] {
      (environment[Self.heardKey] ?? "")
        .split(separator: "|")
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    }

    /// The reading the fake reader returns for the heard lines.
    public var reading: ConversationReading {
      let lastLine = max(heardLines.count - 1, 0)
      switch environment[Self.readingKey] {
      case "asked":
        return ConversationReading(tone: .neutral, style: .casual, askedIndex: lastLine)
      case "tense":
        return ConversationReading(
          tone: .negative, style: .formal, askedIndex: lastLine, toneLineIndex: lastLine)
      default:
        return .unclear
      }
    }

    public var showsFirstRun: Bool { environment[Self.firstRunKey] == "1" }

    public var answeringStyle: AnsweringStyle {
      environment[Self.answerKey] == "myself" ? .iSayIt : .vocalisSpeaks
    }
  }
#endif
