import Foundation

/// Cuts a pasted message into sentences. Plain rules, no model, so it works
/// everywhere and the sentences are always the sender's own words.
enum MessageSentences {
  private static let endings: Set<Character> = [".", "!", "?", "…"]

  /// A sentence ends at ". ", "! ", "? " or a line break, so "9.30" stays whole.
  static func split(_ message: String) -> [String] {
    var sentences: [String] = []
    var current = ""
    let characters = Array(message)
    for (index, character) in characters.enumerated() {
      if character.isNewline {
        close(&current, into: &sentences)
        continue
      }
      current.append(character)
      let next = characters.indices.contains(index + 1) ? characters[index + 1] : nil
      if endings.contains(character), next == nil || next?.isWhitespace == true {
        close(&current, into: &sentences)
      }
    }
    close(&current, into: &sentences)
    return sentences
  }

  /// The sentences that ask something.
  static func questions(in sentences: [String]) -> [String] {
    sentences.filter { $0.hasSuffix("?") }
  }

  private static func close(_ current: inout String, into sentences: inout [String]) {
    let trimmed = current.trimmingCharacters(in: .whitespaces)
    if !trimmed.isEmpty { sentences.append(trimmed) }
    current = ""
  }
}
