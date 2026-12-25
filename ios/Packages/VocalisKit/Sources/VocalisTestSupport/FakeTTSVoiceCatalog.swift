#if DEBUG
  import Foundation
  import VocalisContracts

  /// Deterministic fake for the ``TTSVoiceCatalog`` contract (V3-T01).
  ///
  /// Holds a fixed list of voices and follows the frozen selection rules
  /// exactly: deduplicate identifiers keeping the first input entry, sort by
  /// language raw value ascending, quality descending then identifier
  /// ascending; prefer `preferredIdentifier` only when it is installed and
  /// matches the requested language; otherwise fall back to the best installed
  /// voice.
  public actor FakeTTSVoiceCatalog: TTSVoiceCatalog {
    /// Always ``ServiceOrigin/fake``.
    public nonisolated var origin: ServiceOrigin { .fake }

    private let voices: [TTSVoice]

    /// Creates the fake from `voices`.
    ///
    /// Duplicate identifiers keep the first entry in `voices`.
    public init(voices: [TTSVoice] = []) {
      var seen = Set<String>()
      let unique = voices.filter { seen.insert($0.identifier).inserted }
      self.voices = unique.sorted { lhs, rhs in
        if lhs.language.rawValue != rhs.language.rawValue {
          return lhs.language.rawValue < rhs.language.rawValue
        }
        if lhs.quality != rhs.quality {
          return lhs.quality > rhs.quality
        }
        return lhs.identifier < rhs.identifier
      }
    }

    public func availableVoices() async -> [TTSVoice] {
      voices
    }

    public func availability(
      for language: LanguageTag,
      preferredIdentifier: String?
    ) async -> VoiceAvailability {
      let matching = voices.filter { $0.language == language }
      if !matching.isEmpty {
        let preferred = matching.first { $0.identifier == preferredIdentifier }
        return .available(voice: preferred ?? matching[0])
      }
      let fallback =
        preferredIdentifier.flatMap { identifier in
          voices.first { $0.identifier == identifier }
        } ?? voices.first
      return .unavailable(language: language, fallback: fallback)
    }
  }
#endif
