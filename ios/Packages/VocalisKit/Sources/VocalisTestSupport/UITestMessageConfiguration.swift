#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hook for Message mode UI tests.
  ///
  /// `VOCALIS_UITEST_CHAT_MESSAGE` holds the message the system Paste button
  /// would paste, since a UI test cannot press that button. It also switches on
  /// a reader that gives a positive, casual reading and a "clear and polite"
  /// impression of every wording, so the readings can be asserted.
  ///
  /// Read only by the app's test composition, which exists only in test mode.
  public struct UITestMessageConfiguration: Sendable {
    public static let messageKey = "VOCALIS_UITEST_CHAT_MESSAGE"

    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    public static var current: UITestMessageConfiguration { UITestMessageConfiguration() }

    /// The message to paste, or `nil` when the key is missing or blank.
    public var pastedMessage: String? {
      let value = environment[Self.messageKey]?.trimmingCharacters(in: .whitespacesAndNewlines)
      return value?.isEmpty == false ? value : nil
    }

    /// The reader for the launch: scripted readings with a message, otherwise
    /// `readingWithoutMessage` for what is heard in Talk.
    public func makeReader(
      readingWithoutMessage: ConversationReading = .unclear
    ) -> FakeConversationReader {
      guard pastedMessage != nil else {
        return FakeConversationReader(reading: readingWithoutMessage)
      }
      return FakeConversationReader(
        reading: ConversationReading(
          tone: .positive, style: .casual, askedIndex: 1, toneLineIndex: 0),
        impression: .clearPolite)
    }
  }
#endif
