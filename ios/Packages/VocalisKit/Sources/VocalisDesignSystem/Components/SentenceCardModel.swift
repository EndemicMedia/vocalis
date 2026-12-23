/// Who the words of a card belong to (principle 12).
public enum SentenceSource: String, Sendable, CaseIterable {
  case yourWords, anotherWay, changedByYou, readyMade, suggestion
}

/// The first button of a card: by the user's way of answering.
public enum SentencePrimary: Sendable, CaseIterable {
  case speak, showLarge
}

/// One sentence the user can speak or copy.
public struct SentenceCardModel: Sendable, Equatable, Identifiable {
  public let id: String
  public let source: SentenceSource
  public let text: String
  /// How others may hear it, for example "sounds clear and polite". Never
  /// about the user.
  public let note: String?
  /// The second wording has the filled button.
  public let isFilled: Bool
  /// The user picked this card: only then it has the outline.
  public let isPicked: Bool
  /// True after a successful copy, for as long as the card stays.
  public let isCopied: Bool

  public init(
    id: String,
    source: SentenceSource,
    text: String,
    note: String? = nil,
    isFilled: Bool = false,
    isPicked: Bool = false,
    isCopied: Bool = false
  ) {
    self.id = id
    self.source = source
    self.text = text
    self.note = note
    self.isFilled = isFilled
    self.isPicked = isPicked
    self.isCopied = isCopied
  }
}
