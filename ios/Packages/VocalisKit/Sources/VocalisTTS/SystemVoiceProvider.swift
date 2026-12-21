import VocalisContracts

/// Seam between ``SystemVoiceCatalog`` and the system voice list.
///
/// Tests inject a deterministic stub; production uses the AVFoundation
/// provider on Apple platforms. No AVFoundation type crosses this protocol.
protocol SystemVoiceProviding: Sendable {
  /// Locally installed system voices, in system enumeration order.
  func installedVoices() -> [TTSVoice]
}

#if canImport(AVFoundation)
  import AVFoundation

  /// Live voice list from `AVSpeechSynthesisVoice.speechVoices()`.
  ///
  /// Only voices installed on this device are returned; nothing is downloaded
  /// or cloned (NFR-010, ADR-006).
  struct AVSpeechSynthesisVoiceProvider: SystemVoiceProviding {
    func installedVoices() -> [TTSVoice] {
      AVSpeechSynthesisVoice.speechVoices().compactMap(Self.voice(from:))
    }

    /// Maps one system voice, dropping entries whose language tag is invalid.
    static func voice(from voice: AVSpeechSynthesisVoice) -> TTSVoice? {
      guard let language = LanguageTag(rawValue: voice.language) else {
        return nil
      }
      return TTSVoice(
        identifier: voice.identifier,
        name: voice.name,
        language: language,
        quality: quality(for: voice.quality)
      )
    }

    /// Maps the system quality tier onto the contract tier.
    static func quality(for quality: AVSpeechSynthesisVoiceQuality) -> TTSVoiceQuality {
      switch quality {
      case .premium:
        .premium
      case .enhanced:
        .enhanced
      default:
        .standard
      }
    }
  }
#else
  /// Fallback provider for hosts without AVFoundation.
  struct UnavailableVoiceProvider: SystemVoiceProviding {
    func installedVoices() -> [TTSVoice] {
      []
    }
  }
#endif
