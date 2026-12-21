import VocalisContracts

/// Deterministic ordering shared by ``SystemVoiceCatalog`` and its tests.
enum VoiceCatalogOrdering {
  /// Deduplicates identifiers keeping the first entry, then sorts by language
  /// tag ascending, quality descending and identifier ascending.
  static func ordered(_ voices: [TTSVoice]) -> [TTSVoice] {
    var seen = Set<String>()
    let unique = voices.filter { seen.insert($0.identifier).inserted }
    return unique.sorted(by: isOrderedBefore)
  }

  /// The frozen catalog order for two voices.
  static func isOrderedBefore(_ lhs: TTSVoice, _ rhs: TTSVoice) -> Bool {
    if lhs.language.rawValue != rhs.language.rawValue {
      return lhs.language.rawValue < rhs.language.rawValue
    }
    if lhs.quality != rhs.quality {
      return lhs.quality > rhs.quality
    }
    return lhs.identifier < rhs.identifier
  }
}

/// System-backed ``TTSVoiceCatalog`` (FR-057, FR-058; NFR-042).
///
/// Enumerates only voices installed on this device through
/// ``SystemVoiceProviding``, applies the frozen deterministic order, and
/// resolves offline availability with an explicit fallback. It never downloads
/// or clones a voice.
public struct SystemVoiceCatalog: TTSVoiceCatalog {
  /// Always ``ServiceOrigin/live``.
  public var origin: ServiceOrigin {
    .live
  }

  private let provider: any SystemVoiceProviding

  /// Creates the catalog backed by the system voice list.
  public init() {
    #if canImport(AVFoundation)
      self.init(provider: AVSpeechSynthesisVoiceProvider())
    #else
      self.init(provider: UnavailableVoiceProvider())
    #endif
  }

  /// Creates the catalog with an injected voice-list seam for tests.
  init(provider: any SystemVoiceProviding) {
    self.provider = provider
  }

  public func availableVoices() async -> [TTSVoice] {
    VoiceCatalogOrdering.ordered(provider.installedVoices())
  }

  public func availability(
    for language: LanguageTag,
    preferredIdentifier: String?
  ) async -> VoiceAvailability {
    let voices = await availableVoices()
    let matching = voices.filter { $0.language == language }
    if let first = matching.first {
      let preferred = matching.first { $0.identifier == preferredIdentifier }
      return .available(voice: preferred ?? first)
    }
    let preferredFallback = preferredIdentifier.flatMap { identifier in
      voices.first { $0.identifier == identifier }
    }
    return .unavailable(language: language, fallback: preferredFallback ?? voices.first)
  }

  /// Availability of an offline Brazilian Portuguese voice (FR-057).
  ///
  /// The returned ``VoiceAvailability`` is the typed state behind the
  /// plain-language explanation: ``VoiceAvailability/unavailable(language:fallback:)``
  /// carries the best installed fallback voice for the UI to speak with while
  /// it explains that pt-BR is missing.
  public func brazilianPortugueseAvailability(
    preferredIdentifier: String? = nil
  ) async -> VoiceAvailability {
    await availability(for: .brazilianPortuguese, preferredIdentifier: preferredIdentifier)
  }
}
