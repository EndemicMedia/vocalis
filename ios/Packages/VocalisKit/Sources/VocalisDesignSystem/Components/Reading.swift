/// What the status says about listening (section 6.2.2).
public enum HearingState: String, Sendable, CaseIterable {
  case listening, listeningToYou, speaking, paused, live, notListening
}

/// Which reading of the conversation.
public enum ReadingKind: String, Sendable, CaseIterable {
  case tone, style, sound
}

/// The word of a reading. Each has its own drawn shape.
public enum ReadingValue: String, Sendable, CaseIterable {
  case positive, negative, neutral, mixed, unclear
  case formal, casual, playful
  case steady, louder, faster, overlapping
}

/// One reading of the conversation, from everyone's words. It describes and
/// never grades. It is not tappable.
public struct Reading: Sendable, Equatable, Identifiable {
  public let kind: ReadingKind
  public let value: ReadingValue
  public let isProbable: Bool

  public var id: ReadingKind { kind }

  public init(kind: ReadingKind, value: ReadingValue, isProbable: Bool = false) {
    self.kind = kind
    self.value = value
    self.isProbable = isProbable
  }
}
