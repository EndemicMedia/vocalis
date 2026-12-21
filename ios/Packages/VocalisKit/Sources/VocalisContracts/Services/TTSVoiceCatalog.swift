/// Quality tier of a locally installed system voice.
///
/// Raw values mirror the system voice quality tiers (standard, enhanced,
/// premium) without importing AVFoundation. Higher raw value means higher
/// quality and wins when the catalog selects a voice deterministically.
public enum TTSVoiceQuality: Int, Hashable, Sendable, Codable, CaseIterable, Comparable {
  /// Compact standard quality.
  case standard = 1

  /// Enhanced quality.
  case enhanced = 2

  /// Premium quality.
  case premium = 3

  /// Lower quality sorts first.
  public static func < (lhs: TTSVoiceQuality, rhs: TTSVoiceQuality) -> Bool {
    lhs.rawValue < rhs.rawValue
  }
}

/// One locally installed system voice, described without AVFoundation types.
///
/// Voice metadata is system data, never user content. `identifier` is the
/// system voice identifier used to select the voice; `name` is its display
/// name.
public struct TTSVoice: Identifiable, Hashable, Sendable, Codable {
  /// System voice identifier, for example
  /// `com.apple.ttsbundle.Samantha-compact`.
  public let identifier: String

  /// Display name of the voice.
  public let name: String

  /// Language the voice speaks.
  public let language: LanguageTag

  /// Quality tier of the installed voice.
  public let quality: TTSVoiceQuality

  /// ``identifier``, so voices can be listed by `Identifiable` views.
  public var id: String {
    identifier
  }

  /// Creates a voice description.
  public init(
    identifier: String,
    name: String,
    language: LanguageTag,
    quality: TTSVoiceQuality = .standard
  ) {
    self.identifier = identifier
    self.name = name
    self.language = language
    self.quality = quality
  }
}

/// Result of resolving an offline system voice for a language.
///
/// ``unavailable(language:fallback:)`` is the typed state behind the
/// plain-language explanation and fallback requirement (FR-058): the UI
/// explains that no offline voice exists for the language and still has a
/// voice to speak with when `fallback` is not `nil`. It never leaves the
/// screen blank or silent without a reason.
public enum VoiceAvailability: Hashable, Sendable {
  /// An installed system voice matching the requested language exists.
  case available(voice: TTSVoice)

  /// No installed system voice matches `language`. `fallback` is the best
  /// installed voice to use instead, or `nil` when the device has no usable
  /// system voice at all.
  case unavailable(language: LanguageTag, fallback: TTSVoice?)

  /// `true` for ``available(voice:)``.
  public var isAvailable: Bool {
    if case .available = self {
      return true
    }
    return false
  }

  /// The requested language.
  public var language: LanguageTag {
    switch self {
    case .available(let voice):
      voice.language
    case .unavailable(let language, _):
      language
    }
  }

  /// The voice to speak with now: the matching voice when available, or the
  /// fallback voice when the language is missing. `nil` only when no system
  /// voice is installed at all.
  public var voice: TTSVoice? {
    switch self {
    case .available(let voice):
      voice
    case .unavailable(_, let fallback):
      fallback
    }
  }

  /// The fallback voice for ``unavailable(language:fallback:)``; `nil` when
  /// available or when no fallback exists.
  public var fallbackVoice: TTSVoice? {
    switch self {
    case .available:
      nil
    case .unavailable(_, let fallback):
      fallback
    }
  }
}

/// System voice enumeration and selection (FR-057, FR-058; frozen in V3-T01).
///
/// UI and view models depend only on this protocol and the value types in
/// this file, never on `AVSpeechSynthesisVoice`, `AVSpeechSynthesizer`,
/// AVFoundation/AVFAudio, SwiftData or concrete catalog services. The
/// `VocalisTTS` implementation enumerates locally installed system voices;
/// `VocalisTestSupport` provides a deterministic fake.
///
/// Rules every conformer follows:
/// - **Local only.** Only voices installed on the device are returned. No
///   network lookup, download or voice cloning (NFR-010, ADR-006).
/// - **Deterministic order.** ``availableVoices()`` returns each installed
///   voice once, sorted by language tag ascending (`rawValue`), then quality
///   descending (`premium`, `enhanced`, `standard`), then identifier
///   ascending. Duplicate identifiers keep the first entry.
/// - **Explicit selection.** ``availability(for:preferredIdentifier:)``
///   resolves the voice for a language:
///   1. If a voice matches `language` exactly, return
///      ``VoiceAvailability/available(voice:)`` with the preferred voice when
///      its identifier is installed and matching, otherwise the first matching
///      voice in deterministic order.
///   2. Otherwise return ``VoiceAvailability/unavailable(language:fallback:)``.
///      The fallback is the preferred identifier when it is installed for
///      another language, otherwise the first installed voice in deterministic
///      order; `nil` only when no voice is installed.
/// - **No content.** Voice names and identifiers are system metadata, never
///   user content; errors and logs stay content-free (NFR-023).
public protocol TTSVoiceCatalog: AppService {
  /// Installed offline system voices in the deterministic order above.
  func availableVoices() async -> [TTSVoice]

  /// Resolves the offline voice for `language`, honoring
  /// `preferredIdentifier` when it is installed and matches.
  func availability(
    for language: LanguageTag,
    preferredIdentifier: String?
  ) async -> VoiceAvailability
}

extension TTSVoiceCatalog {
  /// Resolves the offline voice for `language` with no preferred identifier.
  public func availability(for language: LanguageTag) async -> VoiceAvailability {
    await availability(for: language, preferredIdentifier: nil)
  }

  /// The installed voice with `identifier`, or `nil` when it is not installed.
  public func voice(withIdentifier identifier: String) async -> TTSVoice? {
    await availableVoices().first { $0.identifier == identifier }
  }

  /// Installed voices for `language`, in deterministic order.
  public func voices(for language: LanguageTag) async -> [TTSVoice] {
    await availableVoices().filter { $0.language == language }
  }
}
