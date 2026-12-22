import Foundation
import VocalisContracts

/// What one successful parse of model output produced (V4-T04).
///
/// Candidate text is normalized (trimmed, control characters removed,
/// whitespace collapsed) but otherwise the model's wording. Entries are
/// deduplicated case-insensitively and capped at the request's candidate
/// count, keeping the model's order.
public struct ExpansionParseResult: Hashable, Sendable {
  /// Valid candidates, in model order.
  public var candidates: [ExpansionCandidatePayload]

  /// Optional ambiguity note, or `nil` when absent, blank or too long.
  public var caveat: String?

  /// `true` when some model output was malformed and dropped while at least
  /// one valid candidate was kept.
  public var isPartial: Bool

  /// `true` when no candidate survived. A successful parse is never empty.
  public var isEmpty: Bool {
    candidates.isEmpty
  }

  /// Creates a parse result.
  public init(
    candidates: [ExpansionCandidatePayload],
    caveat: String? = nil,
    isPartial: Bool = false
  ) {
    self.candidates = candidates
    self.caveat = caveat
    self.isPartial = isPartial
  }
}

/// Parses raw local-model output into validated expansion candidates
/// (V4-T04).
///
/// The model is asked for exactly one JSON object under
/// ``ExpansionOutputContract``:
///
/// ```text
/// {"candidates":[{"text":"...","tone":"..."}],"caveat":"..."}
/// ```
///
/// Parsing is strict first, best-effort second:
///
/// 1. The trimmed output is decoded as a whole. Any extra prose, a code
///    fence, a truncated object or a wrong element type fails this step.
/// 2. When that fails, ``salvageCandidates(from:)`` scans the `candidates`
///    array for a leading run of complete object or string elements and
///    still retains every one it can decode. A salvaged parse is always
///    ``ExpansionParseResult/isPartial``.
///
/// Every entry is then normalized and bounded:
/// - `text` is trimmed to one line; blank or longer than
///   ``Limits/maximumCandidateTextCharacters`` entries are dropped.
/// - `tone` is trimmed to one line, capped at
///   ``Limits/maximumToneCharacters``; a blank label becomes
///   ``fallbackTone``.
/// - The `caveat` is trimmed to one line and dropped when blank or longer
///   than ``Limits/maximumCaveatCharacters``.
/// - Duplicate texts (case-insensitive) are removed, first occurrence wins.
/// - At most the requested number of candidates is kept.
///
/// Errors are content-free ``ExpansionError`` values (NFR-023): blank output
/// throws ``ExpansionError/noCandidates``, output with nothing valid throws
/// ``ExpansionError/malformedOutput`` and an out-of-range candidate count
/// throws ``ExpansionError/invalidConfiguration``.
public struct ExpansionCandidateParser: Sendable {
  /// Bounds applied to parsed output.
  public struct Limits: Hashable, Sendable {
    /// Longest accepted candidate text, in characters.
    public var maximumCandidateTextCharacters: Int

    /// Longest accepted tone label, in characters.
    public var maximumToneCharacters: Int

    /// Longest accepted caveat, in characters.
    public var maximumCaveatCharacters: Int

    /// Limits matching the frozen contracts and the prompt's request.
    public static let `default` = Limits(
      maximumCandidateTextCharacters: ContentLimits.maximumTextLength,
      maximumToneCharacters: ExpansionOutputContract.maximumToneCharacters,
      maximumCaveatCharacters: ExpansionOutputContract.maximumCaveatCharacters
    )

    /// Creates limits.
    public init(
      maximumCandidateTextCharacters: Int = ContentLimits.maximumTextLength,
      maximumToneCharacters: Int = ExpansionOutputContract.maximumToneCharacters,
      maximumCaveatCharacters: Int = ExpansionOutputContract.maximumCaveatCharacters
    ) {
      self.maximumCandidateTextCharacters = maximumCandidateTextCharacters
      self.maximumToneCharacters = maximumToneCharacters
      self.maximumCaveatCharacters = maximumCaveatCharacters
    }
  }

  /// Tone used when the model omits or blanks the label.
  public static let fallbackTone = "neutral"

  /// Bounds applied during parsing.
  public var limits: Limits

  /// Creates a parser.
  public init(limits: Limits = .default) {
    self.limits = limits
  }

  /// Parses `rawOutput` into at most `maxCandidates` valid candidates.
  ///
  /// - Throws: ``ExpansionError/invalidConfiguration`` when `maxCandidates`
  ///   is outside `1...ExpansionRequest.maximumCandidates`;
  ///   ``ExpansionError/noCandidates`` for blank output or an empty candidate
  ///   array; ``ExpansionError/malformedOutput`` when nothing valid survived.
  public func parse(
    _ rawOutput: String,
    maxCandidates: Int = ExpansionRequest.maximumCandidates
  ) throws(ExpansionError) -> ExpansionParseResult {
    try parse(rawOutput, maxCandidates: maxCandidates, extraCandidates: 0)
  }

  /// Like ``parse(_:maxCandidates:)``, keeping up to `extraCandidates` more
  /// entries: the room for the Quick Wit candidate (FR-044).
  func parse(
    _ rawOutput: String,
    maxCandidates: Int,
    extraCandidates: Int
  ) throws(ExpansionError) -> ExpansionParseResult {
    guard
      (ExpansionRequest.minimumCandidates...ExpansionRequest.maximumCandidates)
        .contains(maxCandidates)
    else {
      throw .invalidConfiguration
    }

    let trimmed = rawOutput.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      throw .noCandidates
    }

    if let payload = try? JSONDecoder().decode(
      ExpansionOutputPayload.self,
      from: Data(trimmed.utf8)
    ) {
      return try result(
        from: payload.candidates,
        caveat: payload.caveat,
        maxCandidates: maxCandidates + extraCandidates,
        isPartial: false
      )
    }

    return try result(
      from: Self.salvageCandidates(from: trimmed),
      caveat: Self.salvageCaveat(from: trimmed),
      maxCandidates: maxCandidates + extraCandidates,
      isPartial: true
    )
  }
}

// MARK: - Validation

extension ExpansionCandidateParser {
  /// Normalizes and bounds `entries`, throwing when nothing survives.
  private func result(
    from entries: [ExpansionCandidatePayload],
    caveat: String?,
    maxCandidates: Int,
    isPartial: Bool
  ) throws(ExpansionError) -> ExpansionParseResult {
    guard !entries.isEmpty else {
      throw isPartial ? .malformedOutput : .noCandidates
    }

    var candidates: [ExpansionCandidatePayload] = []
    var seen: Set<String> = []
    var keptPartial = isPartial
    for entry in entries {
      guard let candidate = validated(entry) else {
        keptPartial = true
        continue
      }
      guard seen.insert(ExpansionTextNormalizer.deduplicationKey(candidate.text)).inserted
      else {
        continue
      }
      guard candidates.count < maxCandidates else {
        continue
      }
      candidates.append(candidate)
    }

    guard !candidates.isEmpty else {
      throw .malformedOutput
    }
    return ExpansionParseResult(
      candidates: candidates,
      caveat: normalizedCaveat(caveat),
      isPartial: keptPartial
    )
  }

  /// Returns `entry` normalized and bounded, or `nil` when its text is
  /// unusable.
  private func validated(_ entry: ExpansionCandidatePayload)
    -> ExpansionCandidatePayload?
  {
    let text = ExpansionTextNormalizer.singleLine(entry.text)
    guard !text.isEmpty, text.count <= limits.maximumCandidateTextCharacters
    else {
      return nil
    }
    let tone = ExpansionTextNormalizer.singleLine(entry.tone)
    let boundedTone =
      tone.count > limits.maximumToneCharacters
      ? String(tone.prefix(limits.maximumToneCharacters))
      : tone
    return ExpansionCandidatePayload(
      text: text,
      tone: boundedTone.isEmpty ? Self.fallbackTone : boundedTone
    )
  }

  /// Returns the bounded caveat, or `nil` when it is absent or unusable.
  private func normalizedCaveat(_ caveat: String?) -> String? {
    guard let caveat else {
      return nil
    }
    let line = ExpansionTextNormalizer.singleLine(caveat)
    guard !line.isEmpty, line.count <= limits.maximumCaveatCharacters else {
      return nil
    }
    return line
  }
}

// MARK: - Salvage

extension ExpansionCandidateParser {
  /// Decodes the leading run of complete elements in the `candidates` array.
  ///
  /// Object elements decode as ``ExpansionCandidatePayload``; string
  /// elements become a candidate with an empty tone (normalized later).
  /// Scanning stops at the first incomplete or unknown element, so a
  /// truncated output still returns the candidates that were complete.
  private static func salvageCandidates(from raw: String)
    -> [ExpansionCandidatePayload]
  {
    guard let arrayStart = candidatesArrayStart(in: raw) else {
      return []
    }
    var index = raw.index(after: arrayStart)
    var entries: [ExpansionCandidatePayload] = []
    while index < raw.endIndex {
      let character = raw[index]
      if character.isWhitespace || character == "," {
        index = raw.index(after: index)
        continue
      }
      if character == "]" {
        break
      }
      if character == "{" {
        guard let end = matchingDelimiter(in: raw, from: index, open: "{", close: "}")
        else {
          break
        }
        if let entry = try? JSONDecoder().decode(
          ExpansionCandidatePayload.self,
          from: Data(raw[index...end].utf8)
        ) {
          entries.append(entry)
        }
        index = raw.index(after: end)
        continue
      }
      if character == "\"" {
        guard let end = endOfString(in: raw, from: index) else {
          break
        }
        if let text = decodeStringLiteral(raw[index...end]) {
          entries.append(ExpansionCandidatePayload(text: text, tone: ""))
        }
        index = raw.index(after: end)
        continue
      }
      guard let end = endOfUnknownElement(in: raw, from: index) else {
        break
      }
      index = end
    }
    return entries
  }

  /// Decodes the caveat string when it is complete, ignoring surrounding
  /// malformed output.
  private static func salvageCaveat(from raw: String) -> String? {
    guard let key = raw.range(of: "\"\(ExpansionOutputContract.caveatKey)\"") else {
      return nil
    }
    var index = key.upperBound
    skipWhitespace(in: raw, index: &index)
    guard index < raw.endIndex, raw[index] == ":" else {
      return nil
    }
    index = raw.index(after: index)
    skipWhitespace(in: raw, index: &index)
    guard index < raw.endIndex, raw[index] == "\"" else {
      return nil
    }
    guard let end = endOfString(in: raw, from: index) else {
      return nil
    }
    return decodeStringLiteral(raw[index...end])
  }

  /// Index of the `[` opening the `candidates` array, or `nil`.
  private static func candidatesArrayStart(in raw: String) -> String.Index? {
    guard let key = raw.range(of: "\"\(ExpansionOutputContract.candidatesKey)\"")
    else {
      return nil
    }
    var index = key.upperBound
    skipWhitespace(in: raw, index: &index)
    guard index < raw.endIndex, raw[index] == ":" else {
      return nil
    }
    index = raw.index(after: index)
    skipWhitespace(in: raw, index: &index)
    guard index < raw.endIndex, raw[index] == "[" else {
      return nil
    }
    return index
  }

  /// Advances `index` past whitespace.
  private static func skipWhitespace(in raw: String, index: inout String.Index) {
    while index < raw.endIndex, raw[index].isWhitespace {
      index = raw.index(after: index)
    }
  }

  /// Index of the closing delimiter matching the one at `start`, skipping
  /// string contents.
  private static func matchingDelimiter(
    in raw: String,
    from start: String.Index,
    open: Character,
    close: Character
  ) -> String.Index? {
    var depth = 0
    var index = start
    while index < raw.endIndex {
      let character = raw[index]
      if character == "\"" {
        guard let end = endOfString(in: raw, from: index) else {
          return nil
        }
        index = raw.index(after: end)
        continue
      }
      if character == open {
        depth += 1
      } else if character == close {
        depth -= 1
        if depth == 0 {
          return index
        }
      }
      index = raw.index(after: index)
    }
    return nil
  }

  /// Index of the closing quote of the string starting at `start`, honoring
  /// backslash escapes, or `nil` when the string is incomplete.
  private static func endOfString(in raw: String, from start: String.Index)
    -> String.Index?
  {
    var index = raw.index(after: start)
    var isEscaped = false
    while index < raw.endIndex {
      let character = raw[index]
      if isEscaped {
        isEscaped = false
      } else if character == "\\" {
        isEscaped = true
      } else if character == "\"" {
        return index
      }
      index = raw.index(after: index)
    }
    return nil
  }

  /// Index of the next top-level `,` or `]` after an unknown element, or
  /// `nil` at the end of the output.
  private static func endOfUnknownElement(in raw: String, from start: String.Index)
    -> String.Index?
  {
    var index = start
    while index < raw.endIndex {
      let character = raw[index]
      if character == "," || character == "]" {
        return index
      }
      if character == "\"" {
        guard let end = endOfString(in: raw, from: index) else {
          return nil
        }
        index = raw.index(after: end)
        continue
      }
      index = raw.index(after: index)
    }
    return nil
  }

  /// Decodes one complete JSON string literal, or `nil`.
  private static func decodeStringLiteral(_ literal: Substring) -> String? {
    let object = try? JSONSerialization.jsonObject(
      with: Data(literal.utf8),
      options: [.fragmentsAllowed]
    )
    return object as? String
  }
}
