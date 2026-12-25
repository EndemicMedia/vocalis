import VocalisContracts

/// The kinds of one-line help (`20` section 6.2.8), in order of priority. Their
/// words are a reviewed library in the Talk strings.
public enum TipKind: String, Hashable, Sendable, CaseIterable {
  case slowDown, askedTwice, askWhatTheyMean
}

/// What a tip may depend on. There is no sound reading here, so none can
/// trigger a tip.
public struct TipSituation: Hashable, Sendable {
  public var moment: AnswerMoment
  /// "Show less": no readings and no help line.
  public var isSimple: Bool
  public var isWriting: Bool
  public var tone: ConversationTone?
  public var questionsInARow: Int

  public init(
    moment: AnswerMoment, isSimple: Bool = false, isWriting: Bool = false,
    tone: ConversationTone? = nil, questionsInARow: Int = 0
  ) {
    self.moment = moment
    self.isSimple = isSimple
    self.isWriting = isWriting
    self.tone = tone
    self.questionsInARow = questionsInARow
  }
}

/// Fixed rules: at most one tip, only between turns.
public struct TipPolicy: Hashable, Sendable {
  /// "Not helpful" marks after which a kind is no longer shown.
  public static let mutedAfter = 2

  public var enabled: Set<TipKind>
  private var notHelpful: [TipKind: Int] = [:]

  public init(enabled: Set<TipKind> = Set(TipKind.allCases)) {
    self.enabled = enabled
  }

  /// A marked kind gives way to any unmarked one.
  public mutating func markNotHelpful(_ kind: TipKind) {
    notHelpful[kind, default: 0] += 1
  }

  public func tip(for situation: TipSituation) -> TipKind? {
    guard situation.moment == .listen || situation.moment == .theyAsk, !situation.isSimple,
      !situation.isWriting
    else { return nil }
    return TipKind.allCases
      .filter { enabled.contains($0) && marks($0) < Self.mutedAfter && applies($0, situation) }
      .min { marks($0) < marks($1) }
  }

  private func marks(_ kind: TipKind) -> Int { notHelpful[kind, default: 0] }

  private func applies(_ kind: TipKind, _ situation: TipSituation) -> Bool {
    switch kind {
    case .slowDown: situation.tone == .negative
    case .askedTwice: situation.questionsInARow >= 2
    case .askWhatTheyMean: situation.tone == .mixed
    }
  }
}
