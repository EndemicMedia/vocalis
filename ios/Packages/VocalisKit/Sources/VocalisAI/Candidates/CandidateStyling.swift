import VocalisContracts

/// Style post-processing of model-authored candidates (V5-T03). Never applied
/// to user-authored text (FR-099).
enum CandidateStyling {
  /// Whether the model labelled a candidate as the playful one.
  static func isPlayful(_ label: String) -> Bool {
    hint(forLabel: label) == .playful
  }

  /// Tone hint for display (FR-043): urgent mode wins, then the model's label,
  /// then the selected style. `nil` when none says anything.
  static func toneHint(label: String, mode: ExpansionPromptMode, style: StyleProfile?)
    -> ToneHint?
  {
    if mode == .urgent {
      return .urgent
    }
    if let hint = hint(forLabel: label) {
      return hint
    }
    return switch style?.content.tone {
    case .warm: .warm
    case .witty: .playful
    case .formal: .serious
    case .neutral: .neutral
    case .casual, .concise, nil: nil
    }
  }

  /// Removes emoji the model added; those already in `fragment` stay.
  static func removingEmoji(from text: String, keepingThoseIn fragment: String) -> String {
    let kept = Set(fragment.filter(isEmoji))
    let stripped = text.filter { !isEmoji($0) || kept.contains($0) }
    guard stripped.count != text.count else {
      return text
    }
    return stripped.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  /// Digits, `#` and `*` have the Unicode emoji property; an ASCII base is
  /// never treated as emoji, so numbers cannot be lost.
  private static func isEmoji(_ character: Character) -> Bool {
    guard let first = character.unicodeScalars.first, !first.isASCII else {
      return false
    }
    return first.properties.isEmojiPresentation
      || (first.properties.isEmoji && character.unicodeScalars.contains("\u{FE0F}"))
  }

  private static func hint(forLabel label: String) -> ToneHint? {
    switch label.lowercased() {
    case "warm", "friendly", "kind", "caloroso", "gentil": .warm
    case "playful", "witty", "humorous", "divertido", "espirituoso": .playful
    case "serious", "formal", "sério": .serious
    default: nil
    }
  }
}
